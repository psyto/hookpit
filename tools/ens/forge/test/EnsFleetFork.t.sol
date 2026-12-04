// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test, console2} from "forge-std/Test.sol";
import {
    EnsFleet,
    EnsFleetLib,
    GenRecord,
    IEthRegistrar,
    IUserRegistry,
    IPermissionedResolver,
    IMockERC20
} from "../script/EnsFleet.s.sol";

interface IRegistryAdmin {
    function setResolver(uint256 anyId, address resolver) external;
    function setSubregistry(uint256 anyId, address registry) external;
    function ownerOf(uint256 tokenId) external view returns (address);
}

/// Everything runs on a local fork of Ethereum Sepolia. Nothing is broadcast.
abstract contract SepoliaFork is Test {
    string internal constant RPC = "https://ethereum-sepolia-rpc.publicnode.com";
    string internal constant P = "hookpit";
    uint64 internal constant DURATION = 365 days;

    address internal op = makeAddr("operator");
    address internal scorer = makeAddr("scorer");
    address internal claudeKey = makeAddr("claude-key");
    address internal codexKey = makeAddr("codex-key");
    address internal stranger = makeAddr("stranger");

    address internal hookC1 = makeAddr("hook-claude-g1");
    address internal hookC2 = makeAddr("hook-claude-g2");
    address internal hookX1 = makeAddr("hook-codex-g1");

    function _fork() internal {
        uint256 blk = vm.envOr("FORK_BLOCK", uint256(0));
        if (blk == 0) vm.createSelectFork(RPC);
        else vm.createSelectFork(RPC, blk);
        assertGt(EnsFleetLib.ETH_REGISTRAR.code.length, 0, "registrar code");
        assertGt(EnsFleetLib.UNIVERSAL_RESOLVER.code.length, 0, "UR code");
        assertTrue(IEthRegistrar(EnsFleetLib.ETH_REGISTRAR).isAvailable(P), "hookpit.eth already taken on Sepolia");
        assertEq(IEthRegistrar(EnsFleetLib.ETH_REGISTRAR).ETH_REGISTRY(), EnsFleetLib.ETH_REGISTRY, "registry");
    }

    function _name(string memory agent, uint256 gen) internal pure returns (bytes memory) {
        return EnsFleetLib.dns3(EnsFleetLib.genLabel(gen), agent, P);
    }

    function _text(bytes memory n, string memory k) internal view returns (string memory v) {
        bool ok;
        (ok, v) = EnsFleetLib.resolveText(n, k);
        assertTrue(ok, "UR resolve(text) reverted");
    }

    function _addr(bytes memory n) internal view returns (address a) {
        bool ok;
        (ok, a) = EnsFleetLib.resolveAddr(n);
        assertTrue(ok, "UR resolve(addr) reverted");
    }

    function _gen(string memory agent, uint256 gen, address hook, string memory bp, string memory parent)
        internal
        pure
        returns (GenRecord memory r)
    {
        r = GenRecord({
            agent: agent,
            gen: gen,
            hook: hook,
            practiceBp: bp,
            burden: "0.42",
            parentName: parent,
            sourceSha256: "0x1111111111111111111111111111111111111111111111111111111111111111"
        });
    }
}

/// The library path, with every assertion the demo depends on.
contract EnsFleetForkTest is SepoliaFork {
    bytes32 internal constant SECRET = keccak256("hookpit-test-secret");

    function setUp() public {
        _fork();
        uint64 expiry = uint64(block.timestamp + DURATION);

        vm.startPrank(op);
        EnsFleetLib.setupCommit(op, P, SECRET, DURATION, "hookpit fleet", "https://hookpit.example/");
        vm.warp(block.timestamp + 61);
        vm.roll(block.number + 5);
        EnsFleetLib.registerParent(op, P, SECRET, DURATION);

        EnsFleetLib.spawnAgent(
            op, P, "claude", claudeKey, scorer, "claude ctx", "https://hookpit.example/claude", expiry
        );
        EnsFleetLib.spawnAgent(op, P, "codex", codexKey, scorer, "codex ctx", "https://hookpit.example/codex", expiry);

        EnsFleetLib.spawnGeneration(op, P, _gen("claude", 1, hookC1, "-98.56", ""), expiry);
        EnsFleetLib.spawnGeneration(op, P, _gen("claude", 2, hookC2, "-12.5", "g1.claude.hookpit.eth"), expiry);
        EnsFleetLib.spawnGeneration(op, P, _gen("codex", 1, hookX1, "3.25", ""), expiry);
        vm.stopPrank();
    }

    function test_resolvesThroughUniversalResolver() public view {
        // parent and agents (records written inside the resolver's initialize)
        assertEq(_text(EnsFleetLib.dns1(P), EnsFleetLib.K_CONTEXT), "hookpit fleet");
        assertEq(_text(EnsFleetLib.dns1(P), EnsFleetLib.K_WEB), "https://hookpit.example/");
        assertEq(_text(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT), "claude ctx");
        assertEq(_text(EnsFleetLib.dns2("codex", P), EnsFleetLib.K_WEB), "https://hookpit.example/codex");

        // generations
        bytes memory c2 = _name("claude", 2);
        assertEq(_text(c2, EnsFleetLib.K_GEN), "2");
        assertEq(_text(c2, EnsFleetLib.K_HOOK), vm.toLowercase(vm.toString(hookC2)));
        assertEq(_text(c2, EnsFleetLib.K_PRACTICE), "-12.5");
        assertEq(_text(c2, EnsFleetLib.K_BURDEN), "0.42");
        assertEq(_text(c2, EnsFleetLib.K_PARENT), "g1.claude.hookpit.eth");
        assertEq(_text(c2, EnsFleetLib.K_STATUS), "alive");
        assertEq(_addr(c2), hookC2);
        assertEq(_addr(_name("claude", 1)), hookC1);
        assertEq(_addr(_name("codex", 1)), hookX1);
        assertEq(_text(_name("codex", 1), EnsFleetLib.K_PRACTICE), "3.25");

        // tree shape
        assertEq(
            IUserRegistry(EnsFleetLib.ETH_REGISTRY).getSubregistry(P), EnsFleetLib.fleetRegistry(op, P), "eth->fleet"
        );
        assertEq(IUserRegistry(EnsFleetLib.fleetRegistry(op, P)).findOwner("claude"), claudeKey, "claude owner");
        assertEq(IUserRegistry(EnsFleetLib.agentRegistry(op, P, "codex")).findOwner("g1"), op, "g1 owner");
        // a name that was never created resolves to nothing
        assertEq(_addr(_name("claude", 9)), address(0));
        assertEq(_text(_name("claude", 9), EnsFleetLib.K_PRACTICE), "");
    }

    function test_eac_scorerMaySetPractice() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.prank(scorer);
        r.setText(_name("claude", 2), EnsFleetLib.K_PRACTICE, "7.77");
        assertEq(_text(_name("claude", 2), EnsFleetLib.K_PRACTICE), "7.77");
        // the scorer grant lives on each agent's resolver
        IPermissionedResolver x = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "codex"));
        vm.prank(scorer);
        x.setText(_name("codex", 1), EnsFleetLib.K_PRACTICE, "8.88");
        assertEq(_text(_name("codex", 1), EnsFleetLib.K_PRACTICE), "8.88");
    }

    function test_eac_scorerCannotTouchOtherKeys() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.prank(scorer);
        vm.expectRevert();
        r.setText(_name("claude", 2), EnsFleetLib.K_HOOK, "0xdead");
        vm.prank(scorer);
        vm.expectRevert();
        r.setAddress(_name("claude", 2), 60, abi.encodePacked(stranger));
    }

    function test_eac_agentRefusedOnPractice() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.prank(claudeKey);
        vm.expectRevert();
        r.setText(_name("claude", 2), EnsFleetLib.K_PRACTICE, "9999");
        assertEq(_text(_name("claude", 2), EnsFleetLib.K_PRACTICE), "-12.5");
    }

    function test_eac_agentMaySetOwnProfile() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.startPrank(claudeKey);
        r.setText(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT, "claude, rewritten by itself");
        r.setText(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_WEB, "https://claude.example/");
        vm.stopPrank();
        assertEq(_text(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT), "claude, rewritten by itself");
        assertEq(_text(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_WEB), "https://claude.example/");
    }

    function test_eac_otherAgentRefused() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.prank(codexKey);
        vm.expectRevert();
        r.setText(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT, "codex was here");
        assertEq(_text(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT), "claude ctx");
    }

    function test_eac_strangerRefused() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.startPrank(stranger);
        vm.expectRevert();
        r.setText(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT, "x");
        vm.expectRevert();
        r.setText(_name("claude", 1), EnsFleetLib.K_PRACTICE, "x");
        vm.expectRevert();
        r.linkToRecord(_name("claude", 1), 0);
        IPermissionedResolver f = IPermissionedResolver(EnsFleetLib.fleetResolver(op, P));
        vm.expectRevert();
        f.setText(EnsFleetLib.dns1(P), EnsFleetLib.K_CONTEXT, "x");
        vm.stopPrank();
    }

    function test_eac_agentCannotRepointResolvers() public {
        IUserRegistry fleet = IUserRegistry(EnsFleetLib.fleetRegistry(op, P));
        uint256 claudeId = fleet.findTokenId("claude");
        assertEq(IRegistryAdmin(address(fleet)).ownerOf(claudeId), claudeKey, "agent holds its token");
        vm.startPrank(claudeKey);
        vm.expectRevert();
        IRegistryAdmin(address(fleet)).setResolver(claudeId, stranger);
        vm.expectRevert();
        IRegistryAdmin(address(fleet)).setSubregistry(claudeId, stranger);
        // nor the generations under it
        IUserRegistry agentReg = IUserRegistry(EnsFleetLib.agentRegistry(op, P, "claude"));
        uint256 g1 = agentReg.findTokenId("g1");
        vm.expectRevert();
        IRegistryAdmin(address(agentReg)).setResolver(g1, stranger);
        vm.expectRevert();
        agentReg.unregister(g1);
        // nor relink records on its resolver
        IPermissionedResolver res = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.expectRevert();
        res.linkToRecord(_name("claude", 1), 0);
        vm.stopPrank();
        assertEq(fleet.getResolver("claude"), EnsFleetLib.agentResolver(op, P, "claude"));
        // the operator still can
        vm.prank(op);
        IRegistryAdmin(address(agentReg)).setResolver(g1, address(res));
    }

    /// Known scope limit, asserted so it stays visible: setter grants are per KEY, not per name.
    function test_eac_grantsAreKeyScopedNotNameScoped() public {
        IPermissionedResolver r = IPermissionedResolver(EnsFleetLib.agentResolver(op, P, "claude"));
        vm.prank(claudeKey);
        r.setText(_name("claude", 1), EnsFleetLib.K_CONTEXT, "agent wrote on its generation");
        assertEq(_text(_name("claude", 1), EnsFleetLib.K_CONTEXT), "agent wrote on its generation");
        vm.prank(scorer);
        r.setText(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_PRACTICE, "scorer wrote on the agent name");
    }

    function test_prune_unregisterAloneVsUnlink() public {
        bytes memory c1 = _name("claude", 1);
        IUserRegistry agentReg = IUserRegistry(EnsFleetLib.agentRegistry(op, P, "claude"));

        vm.startPrank(op);
        EnsFleetLib.unregisterGeneration(op, P, "claude", 1);
        vm.stopPrank();
        assertEq(agentReg.getResolver("g1"), address(0), "registry no longer points g1 anywhere");
        assertEq(agentReg.findOwner("g1"), address(0), "token burnt");

        string memory bpAfterUnregister = _text(c1, EnsFleetLib.K_PRACTICE);
        address addrAfterUnregister = _addr(c1);
        console2.log("after unregister only: practice_bp =", bpAfterUnregister);
        console2.log("after unregister only: addr(60)    =", addrAfterUnregister);
        console2.log("after unregister only: status      =", _text(c1, EnsFleetLib.K_STATUS));
        // Wildcard: the UR falls back to claude.hookpit.eth's resolver, which is the same
        // PermissionedResolver and still holds g1's record under g1's namehash.
        assertEq(bpAfterUnregister, "-98.56", "unregister alone still resolves the old record");
        assertEq(addrAfterUnregister, hookC1, "unregister alone still resolves addr(60)");

        vm.startPrank(op);
        EnsFleetLib.unlinkGeneration(op, P, "claude", 1);
        vm.stopPrank();
        string memory bpAfterUnlink = _text(c1, EnsFleetLib.K_PRACTICE);
        address addrAfterUnlink = _addr(c1);
        console2.log("after unregister + unlink: practice_bp =", bpAfterUnlink);
        console2.log("after unregister + unlink: addr(60)    =", addrAfterUnlink);
        assertEq(bpAfterUnlink, "");
        assertEq(_text(c1, EnsFleetLib.K_HOOK), "");
        assertEq(_text(c1, EnsFleetLib.K_STATUS), "");
        assertEq(addrAfterUnlink, address(0));

        // siblings and the agent name are untouched
        assertEq(_addr(_name("claude", 2)), hookC2);
        assertEq(_text(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_CONTEXT), "claude ctx");
    }

    function test_prune_unlinkAloneIsEnoughForReaders() public {
        // the reverse order also tells us which half does the work for a reader
        bytes memory c1 = _name("claude", 1);
        vm.startPrank(op);
        EnsFleetLib.unlinkGeneration(op, P, "claude", 1);
        vm.stopPrank();
        console2.log("after unlink only: practice_bp =", _text(c1, EnsFleetLib.K_PRACTICE));
        console2.log("after unlink only: addr(60)    =", _addr(c1));
        assertEq(_addr(c1), address(0));
        // but the registry still lists g1 as a live subname owned by the operator
        assertEq(IUserRegistry(EnsFleetLib.agentRegistry(op, P, "claude")).findOwner("g1"), op);
    }

    function test_prune_function() public {
        vm.startPrank(op);
        EnsFleetLib.prune(op, P, "claude", 1);
        vm.stopPrank();
        assertEq(_addr(_name("claude", 1)), address(0));
        assertEq(_text(_name("claude", 1), EnsFleetLib.K_PRACTICE), "");
        assertEq(IUserRegistry(EnsFleetLib.agentRegistry(op, P, "claude")).findOwner("g1"), address(0));
        // g1 can be recreated later; writing it again allocates a fresh record for the name
        vm.startPrank(op);
        EnsFleetLib.spawnGeneration(op, P, _gen("claude", 1, hookX1, "1.0", ""), uint64(block.timestamp + 30 days));
        vm.stopPrank();
        assertEq(_addr(_name("claude", 1)), hookX1);
    }
}

/// The script's own run(), one STEP per call, exactly as the real sequence drives it.
contract EnsFleetScriptForkTest is SepoliaFork {
    EnsFleet internal script;

    function setUp() public {
        _fork();
        script = new EnsFleet();
        vm.setEnv("ENS_PARENT", P);
        vm.setEnv("OPERATOR", vm.toString(op));
        vm.setEnv("SCORER", vm.toString(scorer));
        vm.setEnv("CLAUDE_KEY", vm.toString(claudeKey));
        vm.setEnv("CODEX_KEY", vm.toString(codexKey));
        vm.setEnv("ENS_SECRET", vm.toString(keccak256("script-secret")));
    }

    function _step(string memory s) internal {
        vm.setEnv("STEP", s);
        script.run();
    }

    function _genEnv(string memory agent, uint256 gen, address hook, string memory bp, string memory parent) internal {
        vm.setEnv("AGENT", agent);
        vm.setEnv("GEN", vm.toString(gen));
        vm.setEnv("HOOK", vm.toString(hook));
        vm.setEnv("PRACTICE_BP", bp);
        vm.setEnv("BURDEN", "0.42");
        vm.setEnv("PARENT_NAME", parent);
        vm.setEnv("SHA", "0x2222222222222222222222222222222222222222222222222222222222222222");
    }

    function test_scriptSteps() public {
        assertEq(IMockERC20(EnsFleetLib.MOCK_USDC).balanceOf(op), 0);
        _step("commit");
        vm.warp(block.timestamp + 61);
        vm.roll(block.number + 5);
        _step("register");
        vm.setEnv("AGENT", "claude");
        _step("agent");
        vm.setEnv("AGENT", "codex");
        _step("agent");
        _genEnv("claude", 1, hookC1, "-98.56", "");
        _step("gen");
        _genEnv("claude", 2, hookC2, "-12.5", "g1.claude.hookpit.eth");
        _step("gen");
        _genEnv("codex", 1, hookX1, "3.25", "");
        _step("gen");

        assertEq(_addr(_name("claude", 2)), hookC2);
        assertEq(_text(_name("codex", 1), EnsFleetLib.K_PRACTICE), "3.25");
        assertEq(_text(EnsFleetLib.dns2("claude", P), EnsFleetLib.K_WEB), "https://hookpit.example/leaderboard");

        // a re-score through STEP=update
        _genEnv("codex", 1, hookX1, "4.5", "");
        _step("update");
        assertEq(_text(_name("codex", 1), EnsFleetLib.K_PRACTICE), "4.5");

        vm.setEnv("AGENT", "claude");
        vm.setEnv("GEN", "1");
        _step("prune");
        assertEq(_addr(_name("claude", 1)), address(0));
        assertEq(_text(_name("claude", 1), EnsFleetLib.K_PRACTICE), "");
        assertEq(_addr(_name("claude", 2)), hookC2);

        // the agent keys held the subnames, the operator paid with MockUSDC it minted itself
        assertEq(IUserRegistry(EnsFleetLib.fleetRegistry(op, P)).findOwner("codex"), codexKey);
        assertEq(IUserRegistry(EnsFleetLib.ETH_REGISTRY).findOwner(P), op);
    }
}
