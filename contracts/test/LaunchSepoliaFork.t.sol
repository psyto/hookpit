// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test, Vm, console2} from "forge-std/Test.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {IERC20Minimal} from "@uniswap/v4-core/src/interfaces/external/IERC20Minimal.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {StateLibrary} from "@uniswap/v4-core/src/libraries/StateLibrary.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {TickMath} from "@uniswap/v4-core/src/libraries/TickMath.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {PoolSwapTest} from "@uniswap/v4-core/src/test/PoolSwapTest.sol";
import {FlatFee} from "../src/baselines/FlatFee.sol";
import {
    LaunchLib,
    LaunchConfig,
    ILiquidityLauncherLite,
    ILBPStrategyLite,
    ICCALite,
    LaunchMigratorParameters
} from "../script/LaunchSepolia.s.sol";

/// @notice Uniswap's official token launch (LiquidityLauncher -> LBPStrategy -> CCA -> v4) on a Sepolia fork,
///         with hookpit's FlatFee as the hook of the migrated v4 pool.
/// forge test --match-contract LaunchSepoliaForkTest -vv
contract LaunchSepoliaForkTest is Test {
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;

    string constant RPC = "https://ethereum-sepolia-rpc.publicnode.com";
    uint24 constant HOOK_FEE = 10_000; // 1%
    uint64 constant AUCTION_BLOCKS = 20;
    uint64 constant START_DELAY = 10;
    uint128 constant BID = 0.002 ether;

    bytes32 constant SWAP_TOPIC = keccak256("Swap(bytes32,address,int128,int128,uint160,uint128,int24,uint24)");

    IPoolManager pm = IPoolManager(LaunchLib.POOL_MANAGER);
    ILBPStrategyLite strategy = ILBPStrategyLite(LaunchLib.LBP_STRATEGY);

    address deployer = makeAddr("deployer");
    address[3] bidders = [makeAddr("bidder0"), makeAddr("bidder1"), makeAddr("bidder2")];
    address trader = makeAddr("trader");

    struct Gas {
        uint256 hook;
        uint256 launch;
        uint256 bid;
        uint256 migrate;
        uint256 router;
        uint256 swap;
        uint256 claim;
    }

    function setUp() public {
        vm.createSelectFork(vm.envOr("SEPOLIA_RPC_URL", RPC));
        // sanity: the wiring we rely on
        assertEq(strategy.initializerFactory(), LaunchLib.CCA_FACTORY);
        assertEq(strategy.poolManager(), LaunchLib.POOL_MANAGER);
        assertEq(strategy.positionManager(), LaunchLib.POSITION_MANAGER);
    }

    // state shared across the stages (keeps each stage under the stack limit)
    Gas g;
    LaunchConfig c;
    address hook;
    address token;
    ICCALite auction;
    PoolKey key;
    uint256[3] bidIds;

    function test_officialLaunch_withHookpitHook() public {
        vm.deal(deployer, 1 ether);
        for (uint256 i; i < 3; i++) {
            vm.deal(bidders[i], 1 ether);
        }
        vm.deal(trader, 1 ether);

        _deployHook();
        _launch();
        _bid();
        _migrate();
        _swaps();
        _claim();
        _printRealRun();
    }

    /// 1. hook at a mined CREATE2 address (same address the real run will get)
    function _deployHook() internal {
        bytes32 hookSalt;
        (hook, hookSalt) = LaunchLib.mineHook(HOOK_FEE); // off-chain in the real run
        uint256 g0 = gasleft();
        LaunchLib.deployHook(HOOK_FEE, hook, hookSalt);
        g.hook = g0 - gasleft();
        assertEq(uint160(hook) & uint160(0x3fff), LaunchLib.hookFlags(), "hook permission bits");
        assertEq(FlatFee(hook).authorized(), LaunchLib.LBP_STRATEGY);
        assertEq(FlatFee(hook).FEE(), HOOK_FEE);
    }

    /// 2. launcher.multicall(createToken, distributeToken(LBPStrategy))
    function _launch() internal {
        c = LaunchLib.defaultConfig(deployer, "HPTFORK", uint64(block.number) + START_DELAY, AUCTION_BLOCKS);
        token = LaunchLib.tokenAddress(c);
        address predicted = LaunchLib.predictAuction(c, token, hook);

        vm.recordLogs();
        vm.prank(deployer);
        uint256 g0 = gasleft();
        ILiquidityLauncherLite(LaunchLib.LAUNCHER).multicall(LaunchLib.launchCalls(c, token, hook));
        g.launch = g0 - gasleft();
        auction = ICCALite(_initializerFromLogs(vm.getRecordedLogs()));
        assertEq(address(auction), predicted, "predicted CCA address");
        assertEq(auction.token(), token);
        assertEq(auction.endBlock(), LaunchLib.endBlock(c));
        assertEq(IERC20Minimal(token).balanceOf(address(auction)), c.totalSupply - c.reservedTokenAmountForLP);
        assertGe(IERC20Minimal(token).balanceOf(address(strategy)), c.reservedTokenAmountForLP);

        key = LaunchLib.poolKey(token, hook);
        assertEq(strategy.registeredPoolIds(PoolId.unwrap(key.toId())), address(auction), "pool id reserved");
    }

    /// 3a. three bids from three addresses, one block apart
    function _bid() internal {
        vm.roll(c.startBlock);
        uint256 maxPrice = c.floorPriceQ96 * 2;
        for (uint256 i; i < 3; i++) {
            vm.prank(bidders[i]);
            uint256 g0 = gasleft();
            bidIds[i] = auction.submitBid{value: BID}(maxPrice, BID, bidders[i], "");
            if (i == 0) g.bid = g0 - gasleft();
            vm.roll(block.number + 1);
        }
    }

    /// 3b. migrate at migrationBlock (sweepCurrency inside migrate checkpoints the end block itself)
    function _migrate() internal {
        vm.roll(LaunchLib.migrationBlock(c));
        // isGraduated()/currencyRaised() read storage that only moves on a checkpoint; checkpoint the end
        // block so we can assert before migrating (migrate would do it anyway via sweepCurrency).
        auction.checkpoint();
        assertTrue(auction.isGraduated(), "graduated");
        console2.log("currencyRaised (wei)", auction.currencyRaised());
        console2.log("clearingPriceQ96", auction.clearingPrice());

        uint256 deployerEthBefore = deployer.balance;
        vm.recordLogs();
        uint256 g0 = gasleft();
        strategy.migrate(address(auction)); // permissionless
        g.migrate = g0 - gasleft();
        _assertNoMigrationFailure(vm.getRecordedLogs());

        // 4. pool exists with our hook and the dynamic fee
        (uint160 sqrtPriceX96,,, uint24 lpFee) = pm.getSlot0(key.toId());
        assertGt(sqrtPriceX96, 0, "pool initialized");
        assertEq(lpFee, 0, "dynamic pool stored fee stays 0; the hook overrides per swap");
        assertTrue(LPFeeLibrary.isDynamicFee(key.fee));
        assertEq(address(key.hooks), hook);
        assertGt(pm.getLiquidity(key.toId()), 0, "LP minted");
        assertGt(FlatFee(hook).launchTime(), 0, "afterInitialize ran");
        assertEq(strategy.registeredPoolIds(PoolId.unwrap(key.toId())), address(0), "reservation consumed");
        console2.log("pool liquidity", pm.getLiquidity(key.toId()));
        console2.log("leftover ETH to recipient (wei)", deployer.balance - deployerEthBefore);
    }

    /// 4b. ETH -> token, then token -> ETH; the Swap event's fee must be the hook's fee
    function _swaps() internal {
        vm.startPrank(trader);
        uint256 g0 = gasleft();
        PoolSwapTest router = new PoolSwapTest(pm);
        g.router = g0 - gasleft();

        vm.recordLogs();
        g0 = gasleft();
        router.swap{value: 0.0005 ether}(
            key,
            SwapParams({
                zeroForOne: true, amountSpecified: -0.0005 ether, sqrtPriceLimitX96: TickMath.MIN_SQRT_PRICE + 1
            }),
            PoolSwapTest.TestSettings({takeClaims: false, settleUsingBurn: false}),
            ""
        );
        g.swap = g0 - gasleft();
        assertEq(_swapFee(vm.getRecordedLogs(), key.toId()), HOOK_FEE, "swap 1 charged the hook fee");

        uint256 tokensBought = IERC20Minimal(token).balanceOf(trader);
        assertGt(tokensBought, 0);
        console2.log("swap 1: tokens for 0.0005 ETH", tokensBought);
        IERC20Minimal(token).approve(address(router), type(uint256).max);
        vm.recordLogs();
        router.swap(
            key,
            SwapParams({
                zeroForOne: false,
                amountSpecified: -int256(tokensBought / 2),
                sqrtPriceLimitX96: TickMath.MAX_SQRT_PRICE - 1
            }),
            PoolSwapTest.TestSettings({takeClaims: false, settleUsingBurn: false}),
            ""
        );
        assertEq(_swapFee(vm.getRecordedLogs(), key.toId()), HOOK_FEE, "swap 2 charged the hook fee");
        vm.stopPrank();
    }

    /// bidders get their tokens (claimBlock == endBlock)
    function _claim() internal {
        uint256 g0 = gasleft();
        auction.exitBid(bidIds[0]);
        auction.claimTokens(bidIds[0]);
        g.claim = g0 - gasleft();
        assertGt(IERC20Minimal(token).balanceOf(bidders[0]), 0);
        console2.log("bidder0 tokens claimed", IERC20Minimal(token).balanceOf(bidders[0]));
    }

    // ---- helpers ----

    function _initializerFromLogs(Vm.Log[] memory logs) internal view returns (address) {
        bytes32 topic = keccak256(
            "InitializerCreated(address,(address,address,uint64,uint128,address,address,(uint24,int24,address),bytes,bytes))"
        );
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].emitter == address(strategy) && logs[i].topics[0] == topic) {
                return address(uint160(uint256(logs[i].topics[1])));
            }
        }
        revert("no InitializerCreated");
    }

    function _assertNoMigrationFailure(Vm.Log[] memory logs) internal view {
        bytes32 failed = keccak256("MigrationFailed(address,bytes)");
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].emitter == address(strategy) && logs[i].topics[0] == failed) {
                (bytes memory reason) = abi.decode(logs[i].data, (bytes));
                console2.logBytes(reason);
                revert("migration fell back to recovery");
            }
        }
    }

    function _swapFee(Vm.Log[] memory logs, PoolId id) internal view returns (uint24 fee) {
        for (uint256 i; i < logs.length; i++) {
            if (
                logs[i].emitter == address(pm) && logs[i].topics[0] == SWAP_TOPIC
                    && logs[i].topics[1] == PoolId.unwrap(id)
            ) {
                (,,,,, fee) = abi.decode(logs[i].data, (int128, int128, uint160, uint128, int24, uint24));
                return fee;
            }
        }
        revert("no Swap event");
    }

    function _printRealRun() internal view {
        uint256 totalGas = g.hook + g.launch + 3 * g.bid + g.migrate + g.router + g.swap + g.claim;
        uint256 bidsEth = 3 * uint256(BID);
        console2.log("==== real Sepolia run ====");
        console2.log("blocks: start delay", START_DELAY);
        console2.log("blocks: auction", AUCTION_BLOCKS);
        console2.log("blocks: migrate at endBlock + 1; total blocks ~", START_DELAY + AUCTION_BLOCKS + 1);
        console2.log("floorPriceQ96", c.floorPriceQ96);
        console2.log("requiredCurrencyRaised (wei)", c.requiredCurrencyRaised);
        console2.log("gas: hook deploy", g.hook);
        console2.log("gas: launch multicall", g.launch);
        console2.log("gas: one bid", g.bid);
        console2.log("gas: migrate", g.migrate);
        console2.log("gas: swap router deploy", g.router);
        console2.log("gas: swap", g.swap);
        console2.log("gas: exit+claim one bid", g.claim);
        console2.log("gas: total (3 bids)", totalGas);
        console2.log("ETH: bids (wei)", bidsEth);
        console2.log("ETH: gas at 20 gwei (wei)", totalGas * 20 gwei);
        console2.log("ETH: swap (wei)", uint256(0.0005 ether));
    }
}
