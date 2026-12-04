// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Script, console2} from "forge-std/Script.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {TickMath} from "@uniswap/v4-core/src/libraries/TickMath.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {PoolSwapTest} from "@uniswap/v4-core/src/test/PoolSwapTest.sol";
import {HookMiner} from "@uniswap/v4-periphery/src/utils/HookMiner.sol";
import {FlatFee} from "../src/baselines/FlatFee.sol";

// ---------------------------------------------------------------------------------------------
// Minimal ABI mirrors of the deployed Uniswap contracts (liquidity-launcher v3.2.0/v3.3.0 and
// CCA v2.1.0). Only the ABI shape matters; names are local so the build stays light (no solady,
// no CCA submodule).
// ---------------------------------------------------------------------------------------------

/// @dev mirrors liquidity-launcher src/types/Distribution.sol
struct LaunchDistribution {
    address strategy;
    uint128 amount;
    bytes configData;
}

/// @dev mirrors liquidity-launcher src/libraries/MigratorParams.sol PoolParameters
struct LaunchPoolParameters {
    uint24 fee;
    int24 tickSpacing;
    address hook;
}

/// @dev mirrors liquidity-launcher src/libraries/MigratorParams.sol MigratorParameters
struct LaunchMigratorParameters {
    address token;
    address currency;
    uint64 migrationBlock;
    uint128 reservedTokenAmountForLP;
    address recipient;
    address positionRecipient;
    LaunchPoolParameters poolParameters;
    bytes positionDefinitions; // abi.encode(PositionDefinition[])
    bytes lpAllocationSchedule; // abi.encode(LiquidityAllocationBracket[])
}

/// @dev mirrors liquidity-launcher src/types/PositionPlannerTypes.sol PositionDefinition
struct LaunchPositionDefinition {
    int24 offsetLower;
    int24 offsetUpper;
    uint24 weight;
    address overridePositionRecipient;
}

/// @dev mirrors liquidity-launcher LiquidityAllocationBracket
struct LaunchAllocationBracket {
    uint128 lowerThreshold;
    uint24 rate; // mps, 1e7 = 100%
}

/// @dev mirrors CCA v2.1.0 src/interfaces/IContinuousClearingAuction.sol AuctionParameters
struct CCAAuctionParameters {
    address currency;
    address tokensRecipient;
    address fundsRecipient;
    uint64 startBlock;
    uint64 endBlock;
    uint64 claimBlock;
    uint256 tickSpacing;
    address validationHook;
    uint256 floorPrice;
    uint128 requiredCurrencyRaised;
    bytes auctionStepsData;
}

/// @dev mirrors uerc20-factory UERC20Metadata
struct UERC20MetadataLite {
    string description;
    string website;
    string image;
    bytes extraData;
}

interface ILiquidityLauncherLite {
    function multicall(bytes[] calldata data) external payable returns (bytes[] memory results);
    function getGraffiti(address originalCreator) external pure returns (bytes32);
    function createToken(
        address factory,
        string calldata name,
        string calldata symbol,
        uint8 decimals,
        uint128 initialSupply,
        address recipient,
        bytes calldata tokenData
    ) external payable returns (address tokenAddress);
    function distributeToken(address token, LaunchDistribution calldata distribution, bytes32 salt) external payable;
}

interface IUERC20FactoryLite {
    function getUERC20Address(
        string memory name,
        string memory symbol,
        uint8 decimals,
        address recipient,
        bytes32 graffiti
    ) external view returns (address);
}

interface ILBPStrategyLite {
    function migrate(address initializer) external;
    function initializers(address initializer) external view returns (LaunchMigratorParameters memory);
    function registeredPoolIds(bytes32 poolId) external view returns (address);
    function poolManager() external view returns (address);
    function positionManager() external view returns (address);
    function initializerFactory() external view returns (address);
}

interface ICCAFactoryLite {
    function getAddress(address token, uint256 amount, bytes calldata configData, bytes32 salt, address sender)
        external
        view
        returns (address);
}

interface ICCALite {
    function submitBid(uint256 maxPriceQ96, uint128 amount, address owner, bytes calldata hookData)
        external
        payable
        returns (uint256 bidId);
    function checkpoint() external;
    function exitBid(uint256 bidId) external;
    function claimTokens(uint256 bidId) external;
    function sweepUnsoldTokens() external;
    function isGraduated() external view returns (bool);
    function clearingPrice() external view returns (uint256);
    function currencyRaised() external view returns (uint256);
    function totalCleared() external view returns (uint256);
    function floorPrice() external view returns (uint256);
    function tickSpacing() external view returns (uint256);
    function startBlock() external view returns (uint64);
    function endBlock() external view returns (uint64);
    function claimBlock() external view returns (uint64);
    function token() external view returns (address);
}

// ---------------------------------------------------------------------------------------------
// Shared launch plan (used by the fork test and by the script)
// ---------------------------------------------------------------------------------------------

struct LaunchConfig {
    address deployer; // the account that calls the launcher (gets graffiti, recipient of leftovers + LP NFT)
    string name;
    string symbol;
    uint128 totalSupply; // minted into the launcher
    uint128 reservedTokenAmountForLP; // kept by LBPStrategy for the v4 pool; the rest is auctioned
    uint64 startBlock;
    uint64 auctionBlocks; // endBlock = startBlock + auctionBlocks; must divide 1e7
    uint256 floorPriceQ96; // currency per token, Q96, must be a multiple of tickSpacingQ96
    uint256 tickSpacingQ96;
    uint128 requiredCurrencyRaised;
    bytes32 salt; // launcher salt
}

library LaunchLib {
    // ---- Sepolia addresses (verified on chain) ----
    address internal constant LAUNCHER = 0x0000FffFBE8efE702c8703aE3477FF5dE3d319C0; // LiquidityLauncher v3.2.0
    address internal constant LBP_STRATEGY = 0x95434E898Af471945Cab33D5064d2aC1A6Ba2000; // LBPStrategy v3.3.0
    address internal constant CCA_FACTORY = 0x000000001F26a0044BaA66024e7b6599c61963F8; // CCA factory v2.1.0
    address internal constant POOL_MANAGER = 0xE03A1074c86CFeDd5C142C4F04F1a1536e203543;
    address internal constant POSITION_MANAGER = 0x429ba70129df741B2Ca2a85BC3A2a3328e5c09b4;
    address internal constant UERC20_FACTORY = 0x0cDE87c11b959E5eB0924c1abF5250eE3f9bD1B5;
    address internal constant CREATE2_DEPLOYER = 0x4e59b44847b379578588920cA78FbF26c0B4956C;

    uint24 internal constant MPS = 1e7;
    int24 internal constant POOL_TICK_SPACING = 60;

    /// @dev beforeInitialize (13), afterInitialize (12), beforeSwap (7), afterSwap (6)
    function hookFlags() internal pure returns (uint160) {
        return uint160(
            Hooks.BEFORE_INITIALIZE_FLAG | Hooks.AFTER_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG
        );
    }

    function hookCtorArgs(uint24 fee) internal pure returns (bytes memory) {
        return abi.encode(IPoolManager(POOL_MANAGER), LBP_STRATEGY, fee);
    }

    /// @notice Mines a CREATE2 salt (for the canonical CREATE2 deployer) giving exactly our permission bits.
    function mineHook(uint24 fee) internal view returns (address hook, bytes32 salt) {
        (hook, salt) = HookMiner.find(CREATE2_DEPLOYER, hookFlags(), type(FlatFee).creationCode, hookCtorArgs(fee));
    }

    /// @notice Deploys FlatFee through the CREATE2 deployer, or reuses it if it already exists
    ///         (a hook can serve many launches: each launch has a different token, so a different pool).
    function deployHook(uint24 fee) internal returns (address hook) {
        (address mined, bytes32 salt) = mineHook(fee);
        return deployHook(fee, mined, salt);
    }

    function deployHook(uint24 fee, address hook, bytes32 salt) internal returns (address) {
        if (hook.code.length != 0) return hook;
        (bool ok,) = CREATE2_DEPLOYER.call(abi.encodePacked(salt, type(FlatFee).creationCode, hookCtorArgs(fee)));
        require(ok && hook.code.length != 0, "hook deploy failed");
        return hook;
    }

    function endBlock(LaunchConfig memory c) internal pure returns (uint64) {
        return c.startBlock + c.auctionBlocks;
    }

    function migrationBlock(LaunchConfig memory c) internal pure returns (uint64) {
        return endBlock(c) + 1; // strategy requires initializer.endBlock() < migrationBlock
    }

    /// @notice One step selling the supply evenly over `blocks` blocks. Packed (uint24 mps, uint40 blockDelta).
    function stepsData(uint64 blocks) internal pure returns (bytes memory) {
        require(blocks > 0 && MPS % blocks == 0, "auctionBlocks must divide 1e7");
        return abi.encodePacked(uint24(MPS / blocks), uint40(blocks));
    }

    function tokenAddress(LaunchConfig memory c) internal view returns (address) {
        return IUERC20FactoryLite(UERC20_FACTORY)
            .getUERC20Address(c.name, c.symbol, 18, LAUNCHER, ILiquidityLauncherLite(LAUNCHER).getGraffiti(c.deployer));
    }

    function auctionParams(LaunchConfig memory c) internal pure returns (CCAAuctionParameters memory) {
        return CCAAuctionParameters({
            currency: address(0), // native ETH
            tokensRecipient: c.deployer, // unsold auction tokens; must NOT be the strategy
            fundsRecipient: LBP_STRATEGY, // must be the strategy (it sweeps the raise in migrate)
            startBlock: c.startBlock,
            endBlock: endBlock(c),
            claimBlock: endBlock(c),
            tickSpacing: c.tickSpacingQ96,
            validationHook: address(0),
            floorPrice: c.floorPriceQ96,
            requiredCurrencyRaised: c.requiredCurrencyRaised,
            auctionStepsData: stepsData(c.auctionBlocks)
        });
    }

    function migratorParams(LaunchConfig memory c, address token, address hook)
        internal
        pure
        returns (LaunchMigratorParameters memory mp)
    {
        // 100% of the raise goes to the LP; empty definitions => one full-range position from the whole budget.
        LaunchAllocationBracket[] memory brackets = new LaunchAllocationBracket[](1);
        brackets[0] = LaunchAllocationBracket({lowerThreshold: 0, rate: MPS});
        mp = LaunchMigratorParameters({
            token: token,
            currency: address(0),
            migrationBlock: migrationBlock(c),
            reservedTokenAmountForLP: c.reservedTokenAmountForLP,
            recipient: c.deployer,
            positionRecipient: c.deployer,
            poolParameters: LaunchPoolParameters({
                fee: LPFeeLibrary.DYNAMIC_FEE_FLAG, tickSpacing: POOL_TICK_SPACING, hook: hook
            }),
            positionDefinitions: abi.encode(new LaunchPositionDefinition[](0)),
            lpAllocationSchedule: abi.encode(brackets)
        });
    }

    function configData(LaunchConfig memory c, address token, address hook) internal pure returns (bytes memory) {
        return abi.encode(migratorParams(c, token, hook), abi.encode(auctionParams(c)));
    }

    /// @notice createToken (minted into the launcher) + distributeToken(LBPStrategy), for one launcher.multicall.
    function launchCalls(LaunchConfig memory c, address token, address hook)
        internal
        pure
        returns (bytes[] memory calls)
    {
        UERC20MetadataLite memory meta =
            UERC20MetadataLite({description: "hookpit launch test", website: "", image: "", extraData: ""});
        calls = new bytes[](2);
        calls[0] = abi.encodeCall(
            ILiquidityLauncherLite.createToken,
            (UERC20_FACTORY, c.name, c.symbol, 18, c.totalSupply, LAUNCHER, abi.encode(meta))
        );
        calls[1] = abi.encodeCall(
            ILiquidityLauncherLite.distributeToken,
            (
                token,
                LaunchDistribution({
                    strategy: LBP_STRATEGY, amount: c.totalSupply, configData: configData(c, token, hook)
                }),
                c.salt
            )
        );
    }

    /// @notice The CCA address the strategy will create (launcher salt -> strategy salt -> factory CREATE2).
    function predictAuction(LaunchConfig memory c, address token, address hook) internal view returns (address) {
        bytes32 strategySalt = keccak256(abi.encode(c.deployer, c.salt));
        bytes32 initializerSalt = keccak256(abi.encode(strategySalt, migratorParams(c, token, hook)));
        return ICCAFactoryLite(CCA_FACTORY)
            .getAddress(
                token,
                c.totalSupply - c.reservedTokenAmountForLP,
                abi.encode(auctionParams(c)),
                initializerSalt,
                LBP_STRATEGY
            );
    }

    function poolKey(address token, address hook) internal pure returns (PoolKey memory) {
        // native ETH (address 0) always sorts first
        return PoolKey({
            currency0: Currency.wrap(address(0)),
            currency1: Currency.wrap(token),
            fee: LPFeeLibrary.DYNAMIC_FEE_FLAG,
            tickSpacing: POOL_TICK_SPACING,
            hooks: IHooks(hook)
        });
    }

    function poolKeyFor(address auction) internal view returns (PoolKey memory) {
        LaunchMigratorParameters memory mp = ILBPStrategyLite(LBP_STRATEGY).initializers(auction);
        return poolKey(mp.token, mp.poolParameters.hook);
    }

    /// @notice Defaults used by both the test and the script. Floor = 1e-8 ETH per token, 100 auction ticks per floor.
    function defaultConfig(address deployer, string memory symbol, uint64 startBlock, uint64 auctionBlocks)
        internal
        pure
        returns (LaunchConfig memory)
    {
        uint256 tickSpacingQ96 = (uint256(1) << 96) / 1e10; // 1e-10 ETH per token
        return LaunchConfig({
            deployer: deployer,
            name: string.concat("hookpit ", symbol),
            symbol: symbol,
            totalSupply: 20_000_000e18,
            reservedTokenAmountForLP: 10_000_000e18,
            startBlock: startBlock,
            auctionBlocks: auctionBlocks,
            floorPriceQ96: tickSpacingQ96 * 100, // 1e-8 ETH per token
            tickSpacingQ96: tickSpacingQ96,
            requiredCurrencyRaised: 0.003 ether,
            salt: bytes32(0)
        });
    }
}

/// @notice Real-run script for Sepolia. Nothing here holds a key: pass the deployer with
///         `--account <name>` / `--private-key` yourself. Entry points:
///   1. launch:  forge script script/LaunchSepolia.s.sol --rpc-url $SEPOLIA_RPC --broadcast --sig "launch()"
///      env: SYMBOL (default HPT<block>), HOOK_FEE (10000), AUCTION_BLOCKS (20), START_DELAY (10),
///           REQUIRED_RAISED (0.003 ether)
///   2. bid:     ... --sig "bid()"     env: AUCTION, BID_AMOUNT (0.002 ether), BID_MAX_PRICE (2x floor)
///   3. migrate: ... --sig "migrate()" env: AUCTION   (from block migrationBlock = endBlock + 1)
///   4. swap:    ... --sig "swap()"    env: AUCTION, SWAP_ETH (0.0005 ether)
///   5. claim:   ... --sig "claim(uint256)" <bidId>   env: AUCTION (exitBid + claimTokens, after claimBlock)
contract LaunchSepolia is Script {
    function launch() external {
        uint24 fee = uint24(vm.envOr("HOOK_FEE", uint256(10_000)));
        uint64 auctionBlocks = uint64(vm.envOr("AUCTION_BLOCKS", uint256(20)));
        uint64 startDelay = uint64(vm.envOr("START_DELAY", uint256(10)));
        string memory symbol = vm.envOr("SYMBOL", string.concat("HPT", vm.toString(block.number)));

        vm.startBroadcast();
        (, address deployer,) = vm.readCallers();

        LaunchConfig memory c =
            LaunchLib.defaultConfig(deployer, symbol, uint64(block.number) + startDelay, auctionBlocks);
        c.requiredCurrencyRaised = uint128(vm.envOr("REQUIRED_RAISED", uint256(c.requiredCurrencyRaised)));

        // HOOK (optional): an already-deployed hookpit hook (authorized = LBPStrategy), e.g. a generation winner
        address hook = vm.envOr("HOOK", address(0));
        if (hook == address(0)) {
            hook = LaunchLib.deployHook(fee);
        } else {
            require(hook.code.length > 0, "HOOK has no code");
        }
        address token = LaunchLib.tokenAddress(c);
        address auction = LaunchLib.predictAuction(c, token, hook);
        ILiquidityLauncherLite(LaunchLib.LAUNCHER).multicall(LaunchLib.launchCalls(c, token, hook));
        vm.stopBroadcast();

        console2.log("hook             ", hook);
        console2.log("hook fee (pips)  ", fee);
        console2.log("token            ", token);
        console2.log("AUCTION (CCA)    ", auction);
        console2.log("startBlock       ", c.startBlock);
        console2.log("endBlock         ", LaunchLib.endBlock(c));
        console2.log("claimBlock       ", LaunchLib.endBlock(c));
        console2.log("migrationBlock   ", LaunchLib.migrationBlock(c));
        console2.log("floorPriceQ96    ", c.floorPriceQ96);
        console2.log("requiredRaised   ", c.requiredCurrencyRaised);
    }

    function bid() external {
        ICCALite auction = ICCALite(vm.envAddress("AUCTION"));
        uint128 amount = uint128(vm.envOr("BID_AMOUNT", uint256(0.002 ether)));
        uint256 maxPrice = vm.envOr("BID_MAX_PRICE", auction.floorPrice() * 2);
        vm.startBroadcast();
        (, address bidder,) = vm.readCallers();
        uint256 bidId = auction.submitBid{value: amount}(maxPrice, amount, bidder, "");
        vm.stopBroadcast();
        console2.log("bidId", bidId);
        console2.log("currencyRaised so far", auction.currencyRaised());
    }

    function migrate() external {
        address auction = vm.envAddress("AUCTION");
        vm.startBroadcast();
        ILBPStrategyLite(LaunchLib.LBP_STRATEGY).migrate(auction);
        vm.stopBroadcast();
        PoolKey memory key = LaunchLib.poolKeyFor(auction);
        console2.log("graduated", ICCALite(auction).isGraduated());
        console2.log("clearingPriceQ96", ICCALite(auction).clearingPrice());
        console2.log("pool hook", address(key.hooks));
    }

    function swap() external {
        address auction = vm.envAddress("AUCTION");
        uint256 ethIn = vm.envOr("SWAP_ETH", uint256(0.0005 ether));
        PoolKey memory key = LaunchLib.poolKeyFor(auction);
        vm.startBroadcast();
        PoolSwapTest router = new PoolSwapTest(IPoolManager(LaunchLib.POOL_MANAGER));
        router.swap{value: ethIn}(
            key,
            SwapParams({
                zeroForOne: true, amountSpecified: -int256(ethIn), sqrtPriceLimitX96: TickMath.MIN_SQRT_PRICE + 1
            }),
            PoolSwapTest.TestSettings({takeClaims: false, settleUsingBurn: false}),
            ""
        );
        vm.stopBroadcast();
        console2.log("swap router", address(router));
        console2.log("check the PoolManager Swap event: fee field should equal the hook fee");
    }

    function claim(uint256 bidId) external {
        ICCALite auction = ICCALite(vm.envAddress("AUCTION"));
        vm.startBroadcast();
        auction.exitBid(bidId);
        auction.claimTokens(bidId);
        vm.stopBroadcast();
    }
}
