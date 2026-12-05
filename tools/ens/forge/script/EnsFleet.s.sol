// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Script, console2} from "forge-std/Script.sol";

// ---------------------------------------------------------------------------------------------
// hookpit's agent fleet as an ENSv2 subtree on Sepolia.
//
//   <P>.eth                      fleet       registered on the official ETHRegistrar
//   ├─ claude.<P>.eth            agent       our fleet UserRegistry, the agent's own resolver
//   │   ├─ g1.claude.<P>.eth     generation  the agent's UserRegistry, one hook per generation
//   │   └─ g2.claude.<P>.eth
//   └─ codex.<P>.eth
//       └─ g1.codex.<P>.eth ...
//
// Every registry and resolver is a VerifiableFactory proxy of ENS's own implementations, so
// nothing of ours is deployed as bytecode. Their addresses are predicted from (operator, salt),
// which is why nothing below is hard-coded except the ENS deployment itself.
//
// Addresses: docs.ens.domains/learn/deployments#sepolia-ensv2 (contracts-v2 07e55a05,
// "Sepolia v2 redeploy (2026-10-01)"). These are the contracts viem's default Sepolia
// universal resolver (0xeeee...eeee) routes to. Do NOT mix in <other-project>'s family (ETHRegistrar
// 0xAbe76F6C...): it is a pre-redeploy family, and a name registered there does not resolve
// through the default path.
//
// ABI mirrors only: the deployed ABI is what counts (<other-project> spikes S1: main-branch source and a
// deployed beta differed). These were taken from contracts-v2 deployments/sepolia/*.json.
// ---------------------------------------------------------------------------------------------

interface IEthRegistrar {
    function makeCommitment(
        string calldata label,
        address owner,
        bytes32 secret,
        address subregistry,
        address resolver,
        uint64 duration,
        bytes32 referrer
    ) external pure returns (bytes32);
    function commit(bytes32 commitment) external;
    function commitmentAt(bytes32 commitment) external view returns (uint64);
    function register(
        string calldata label,
        address owner,
        bytes32 secret,
        address subregistry,
        address resolver,
        uint64 duration,
        address paymentToken,
        bytes32 referrer
    ) external returns (uint256);
    function isAvailable(string calldata label) external view returns (bool);
    function getRegisterPrice(string calldata label, uint64 duration, address paymentToken)
        external
        view
        returns (uint256 base, uint256 premium);
    function MIN_COMMITMENT_AGE() external view returns (uint64);
    function MAX_COMMITMENT_AGE() external view returns (uint64);
    function ETH_REGISTRY() external view returns (address);
}

interface IVerifiableFactory {
    function deployProxy(address implementation, uint256 salt, bytes calldata data) external returns (address);
    function predictProxyAddress(address deployer, uint256 salt) external view returns (address);
}

struct Grant {
    address account;
    uint256 roleBitmap;
}

/// @dev UserRegistry (a PermissionedRegistry behind a UUPS proxy)
interface IUserRegistry {
    function initialize(Grant[] calldata grants) external;
    function register(
        string calldata label,
        address owner,
        address registry,
        address resolver,
        uint256 roleBitmap,
        uint64 expiry
    ) external returns (uint256 tokenId);
    function unregister(uint256 anyId) external;
    function setParent(address parent, string calldata label) external;
    function getSubregistry(string calldata label) external view returns (address);
    function getResolver(string calldata label) external view returns (address);
    function findOwner(string calldata label) external view returns (address);
    function findTokenId(string calldata label) external view returns (uint256);
    function findExpiry(string calldata label) external view returns (uint64);
    function hasRoles(uint256 anyId, uint256 roleBitmap, address account) external view returns (bool);
}

/// @dev PermissionedResolver. Note the shapes: names are DNS-encoded bytes, not namehashes.
interface IPermissionedResolver {
    function initialize(Grant[] calldata grants, bytes[] calldata calls) external;
    function setText(bytes calldata name, string calldata key, string calldata value) external;
    function setAddress(bytes calldata name, uint256 coinType, bytes calldata addressBytes) external;
    function multicall(bytes[] calldata calls) external returns (bytes[] memory);
    function grantSetterRoles(bytes calldata setter, address account) external returns (bool);
    function grantRootRoles(uint256 roleBitmap, address account) external returns (bool);
    function revokeRoles(uint256 resource, uint256 roleBitmap, address account) external returns (bool);
    function linkToRecord(bytes calldata sourceName, uint256 recordId) external;
    function decodeSetter(bytes calldata setter)
        external
        pure
        returns (bytes memory arg, uint256 resource, uint256 roleBitmap);
    function text(bytes32 node, string calldata key) external view returns (string memory);
}

interface IUniversalResolver {
    function resolve(bytes calldata name, bytes calldata data) external view returns (bytes memory, address);
}

interface IMockERC20 {
    function mint(address to, uint256 amount) external;
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address) external view returns (uint256);
    function allowance(address, address) external view returns (uint256);
}

/// @notice One agent generation's public facts, as written to ENS.
struct GenRecord {
    string agent; // "claude" | "codex"
    uint256 gen; // 1, 2, ...
    address hook; // the hook contract (also published as addr(60))
    string practiceBp; // practice score in bp, as text ("-98.56")
    string burden; // burden metric, as text
    string parentName; // "g1.codex.hookpit.eth" or "" for a root generation
    string sourceSha256; // 0x-prefixed sha256 of the hook source
}

library EnsFleetLib {
    // ---- ENSv2 on Sepolia (official, docs.ens.domains/learn/deployments) --------------------
    address internal constant ETH_REGISTRAR = 0xf633e7FC17e2bbE0D0965D18ec1821dcB754a3d3;
    address internal constant ETH_REGISTRY = 0xD4eBcbBdF463C9c45784603Db0dDD499BC44A8B4;
    address internal constant VERIFIABLE_FACTORY = 0xDa70306C98E97eCe36F997a21368e53298572991;
    address internal constant USER_REGISTRY_IMPL = 0x9BD8a88719068D09ecee662f36C0E3856708366a;
    address internal constant PERMISSIONED_RESOLVER_IMPL = 0x115eb53F0c60696633855F90b138178Fb40b2b2C;
    address internal constant MOCK_USDC = 0x240b0316Df57887DBBE58b586508b19e633a14aa;
    /// @dev viem's default `ensUniversalResolver` for sepolia; proxies to UniversalResolverV2 0x24e1d8e0...
    address internal constant UNIVERSAL_RESOLVER = 0xeEeEEEeE14D718C2B47D9923Deab1335E144EeEe;

    // ---- roles ----------------------------------------------------------------------------
    uint256 internal constant ALL_ROLES = 0x1111111111111111111111111111111111111111111111111111111111111111;
    // registry (RegistryRolesLib)
    uint256 internal constant ROLE_UNREGISTER = 1 << 12;
    uint256 internal constant ROLE_RENEW = 1 << 16;
    uint256 internal constant ROLE_SET_RESOLVER = 1 << 24;
    // resolver (PermissionedResolverLib)
    uint256 internal constant ROLE_SET_ADDRESS = 1 << 0;
    uint256 internal constant ROLE_SET_TEXT = 1 << 4;

    uint256 internal constant COIN_TYPE_ETH = 60;

    // ---- text record keys -----------------------------------------------------------------
    // ENSIP-26
    string internal constant K_CONTEXT = "agent-context";
    string internal constant K_WEB = "agent-endpoint[web]";
    // hookpit's own (namespaced so they cannot collide with a future ENSIP key)
    string internal constant K_GEN = "hookpit.generation";
    string internal constant K_HOOK = "hookpit.hook";
    string internal constant K_PRACTICE = "hookpit.practice_bp";
    string internal constant K_BURDEN = "hookpit.burden";
    string internal constant K_PARENT = "hookpit.parent";
    string internal constant K_SHA = "hookpit.source_sha256";
    string internal constant K_STATUS = "hookpit.status";

    // ---- deterministic addresses ----------------------------------------------------------
    function salt(string memory what, string memory parentLabel) internal pure returns (uint256) {
        return uint256(keccak256(abi.encode("hookpit.ens.v1", what, parentLabel)));
    }

    function predict(address operator, string memory what, string memory parentLabel) internal view returns (address) {
        return IVerifiableFactory(VERIFIABLE_FACTORY).predictProxyAddress(operator, salt(what, parentLabel));
    }

    function fleetRegistry(address op, string memory p) internal view returns (address) {
        return predict(op, "fleet.registry", p);
    }

    function fleetResolver(address op, string memory p) internal view returns (address) {
        return predict(op, "fleet.resolver", p);
    }

    function agentRegistry(address op, string memory p, string memory agent) internal view returns (address) {
        return predict(op, string.concat("agent.registry.", agent), p);
    }

    function agentResolver(address op, string memory p, string memory agent) internal view returns (address) {
        return predict(op, string.concat("agent.resolver.", agent), p);
    }

    // ---- names ----------------------------------------------------------------------------
    function dns1(string memory a) internal pure returns (bytes memory) {
        return abi.encodePacked(uint8(bytes(a).length), a, uint8(3), "eth", uint8(0));
    }

    function dns2(string memory a, string memory b) internal pure returns (bytes memory) {
        return abi.encodePacked(uint8(bytes(a).length), a, uint8(bytes(b).length), b, uint8(3), "eth", uint8(0));
    }

    function dns3(string memory a, string memory b, string memory c) internal pure returns (bytes memory) {
        return abi.encodePacked(
            uint8(bytes(a).length), a, uint8(bytes(b).length), b, uint8(bytes(c).length), c, uint8(3), "eth", uint8(0)
        );
    }

    function namehash(bytes memory dns) internal pure returns (bytes32 node) {
        return _namehash(dns, 0);
    }

    function _namehash(bytes memory dns, uint256 off) private pure returns (bytes32) {
        uint256 len = uint8(dns[off]);
        if (len == 0) return bytes32(0);
        bytes memory label = new bytes(len);
        for (uint256 i; i < len; ++i) {
            label[i] = dns[off + 1 + i];
        }
        return keccak256(abi.encodePacked(_namehash(dns, off + 1 + len), keccak256(label)));
    }

    function genLabel(uint256 gen) internal pure returns (string memory) {
        return string.concat("g", _u(gen));
    }

    function _u(uint256 v) internal pure returns (string memory) {
        if (v == 0) return "0";
        bytes memory b;
        while (v != 0) {
            b = abi.encodePacked(bytes1(uint8(48 + v % 10)), b);
            v /= 10;
        }
        return string(b);
    }

    function _hex(address a) internal pure returns (string memory) {
        bytes memory s = new bytes(42);
        s[0] = "0";
        s[1] = "x";
        bytes16 sym = "0123456789abcdef";
        for (uint256 i; i < 20; ++i) {
            uint8 b = uint8(uint160(a) >> (8 * (19 - i)));
            s[2 + 2 * i] = sym[b >> 4];
            s[3 + 2 * i] = sym[b & 0x0f];
        }
        return string(s);
    }

    function _setText(bytes memory name, string memory k, string memory v) private pure returns (bytes memory) {
        return abi.encodeCall(IPermissionedResolver.setText, (name, k, v));
    }

    // =========================================================================================
    // Step 1 (tx: mint?, approve, 2 proxies, commit; registration costs 8 MockUSDC for 365 days). The commitment must then age
    // MIN_COMMITMENT_AGE (60 s) and at most MAX_COMMITMENT_AGE (1 day) before step 2.
    // =========================================================================================
    function setupCommit(
        address operator,
        string memory p,
        bytes32 secret,
        uint64 duration,
        string memory contextText,
        string memory webUrl
    ) internal returns (bytes32 commitment) {
        IEthRegistrar rar = IEthRegistrar(ETH_REGISTRAR);
        require(rar.isAvailable(p), "parent label not available");
        _fundFee(operator, p, duration);

        // fleet registry: holds claude/codex. operator holds every root role.
        address reg = _deployRegistry(operator, "fleet.registry", p);
        // fleet resolver: records of <P>.eth, written inside initialize (role checks are skipped
        // while initializing, so the records cost no extra transaction)
        address res = _deployResolver(operator, "fleet.resolver", p, dns1(p), contextText, webUrl);
        require(reg == fleetRegistry(operator, p) && res == fleetResolver(operator, p), "prediction drifted");

        commitment = rar.makeCommitment(p, operator, secret, reg, res, duration, bytes32(0));
        rar.commit(commitment);
    }

    function _fundFee(address operator, string memory p, uint64 duration) private {
        // fees are MockUSDC on Sepolia; MockUSDC.mint is open to anyone
        (uint256 base, uint256 premium) = IEthRegistrar(ETH_REGISTRAR).getRegisterPrice(p, duration, MOCK_USDC);
        uint256 fee = base + premium;
        if (IMockERC20(MOCK_USDC).balanceOf(operator) < fee) IMockERC20(MOCK_USDC).mint(operator, fee);
        if (IMockERC20(MOCK_USDC).allowance(operator, ETH_REGISTRAR) < fee) {
            IMockERC20(MOCK_USDC).approve(ETH_REGISTRAR, fee);
        }
    }

    function _rootGrant(address operator) private pure returns (Grant[] memory g) {
        g = new Grant[](1);
        g[0] = Grant(operator, ALL_ROLES);
    }

    function _deployRegistry(address operator, string memory what, string memory p) private returns (address) {
        return IVerifiableFactory(VERIFIABLE_FACTORY)
            .deployProxy(
                USER_REGISTRY_IMPL, salt(what, p), abi.encodeCall(IUserRegistry.initialize, (_rootGrant(operator)))
            );
    }

    function _deployResolver(
        address operator,
        string memory what,
        string memory p,
        bytes memory name,
        string memory contextText,
        string memory webUrl
    ) private returns (address) {
        bytes[] memory calls = new bytes[](2);
        calls[0] = _setText(name, K_CONTEXT, contextText);
        calls[1] = _setText(name, K_WEB, webUrl);
        return IVerifiableFactory(VERIFIABLE_FACTORY)
            .deployProxy(
                PERMISSIONED_RESOLVER_IMPL,
                salt(what, p),
                abi.encodeCall(IPermissionedResolver.initialize, (_rootGrant(operator), calls))
            );
    }

    // =========================================================================================
    // Step 2 (1 tx): register <P>.eth with our registry and resolver hung under it.
    // =========================================================================================
    function registerParent(address operator, string memory p, bytes32 secret, uint64 duration) internal {
        IEthRegistrar(ETH_REGISTRAR)
            .register(
                p,
                operator,
                secret,
                fleetRegistry(operator, p),
                fleetResolver(operator, p),
                duration,
                MOCK_USDC,
                bytes32(0)
            );
    }

    // =========================================================================================
    // Step 3, per agent (3 tx): the agent's registry + resolver, then claude.<P>.eth.
    //
    // Enhanced Access Control on the agent's resolver:
    //   operator  every root role (creates generations, prunes)
    //   agentKey  ROLE_SET_TEXT for agent-context and agent-endpoint[web] only (its own profile)
    //   scorer    ROLE_SET_TEXT for hookpit.practice_bp only (agents cannot grade themselves)
    // A setter grant is scoped by KEY, not by name (<other-project> FEEDBACK-ENS §3): it covers every name
    // this resolver serves. That is why each agent gets its own resolver: the resolver instance
    // is the trust boundary.
    // =========================================================================================
    function spawnAgent(
        address operator,
        string memory p,
        string memory agent,
        address agentKey,
        address scorer,
        string memory contextText,
        string memory webUrl,
        uint64 expiry
    ) internal {
        bytes memory an = dns2(agent, p);
        address reg = _deployRegistry(operator, string.concat("agent.registry.", agent), p);
        address res = _deployResolver(operator, string.concat("agent.resolver.", agent), p, an, contextText, webUrl);
        require(reg == agentRegistry(operator, p, agent) && res == agentResolver(operator, p, agent), "drift");

        // claude.<P>.eth: owned by the agent's key, which may only renew it. It cannot repoint
        // the resolver or the subregistry (no ROLE_SET_RESOLVER / ROLE_SET_SUBREGISTRY).
        IUserRegistry(fleetRegistry(operator, p)).register(agent, agentKey, reg, res, ROLE_RENEW, expiry);
        // canonical-name back-pointer (optional for forward resolution; the ENS app/indexer uses it)
        IUserRegistry(reg).setParent(fleetRegistry(operator, p), agent);

        _grantSetters(res, an, agentKey, scorer);
    }

    function _grantSetters(address res, bytes memory an, address agentKey, address scorer) private {
        IPermissionedResolver r = IPermissionedResolver(res);
        // the name in the setter is ignored by decodeSetter; only selector + key matter
        if (agentKey != address(0)) {
            r.grantSetterRoles(_setText(an, K_CONTEXT, ""), agentKey);
            r.grantSetterRoles(_setText(an, K_WEB, ""), agentKey);
        }
        if (scorer != address(0)) r.grantSetterRoles(_setText(an, K_PRACTICE, ""), scorer);
    }

    // =========================================================================================
    // Per generation (2 tx): g<N>.<agent>.<P>.eth and its records in one multicall.
    // =========================================================================================
    function spawnGeneration(address operator, string memory p, GenRecord memory r, uint64 expiry) internal {
        string memory gl = genLabel(r.gen);
        address res = agentResolver(operator, p, r.agent);
        IUserRegistry(agentRegistry(operator, p, r.agent))
            .register(gl, operator, address(0), res, ROLE_UNREGISTER | ROLE_RENEW | ROLE_SET_RESOLVER, expiry);
        writeGeneration(operator, p, r);
    }

    /// @dev also used to update a living generation (a re-score, a new burden figure)
    function writeGeneration(address operator, string memory p, GenRecord memory r) internal {
        bytes memory n = dns3(genLabel(r.gen), r.agent, p);
        bytes[] memory calls = new bytes[](8);
        calls[0] = _setText(n, K_GEN, _u(r.gen));
        calls[1] = _setText(n, K_HOOK, _hex(r.hook));
        calls[2] = _setText(n, K_PRACTICE, r.practiceBp);
        calls[3] = _setText(n, K_BURDEN, r.burden);
        calls[4] = _setText(n, K_PARENT, r.parentName);
        calls[5] = _setText(n, K_SHA, r.sourceSha256);
        calls[6] = _setText(n, K_STATUS, "alive");
        calls[7] = abi.encodeCall(IPermissionedResolver.setAddress, (n, COIN_TYPE_ETH, abi.encodePacked(r.hook)));
        IPermissionedResolver(agentResolver(operator, p, r.agent)).multicall(calls);
    }

    /// @dev free-form text records on a living generation (e.g. the final-exam outcome, the Sepolia launch)
    function noteGeneration(address operator, string memory p, string memory agent, uint256 gen, string[] memory keys, string[] memory vals)
        internal
    {
        bytes memory n = dns3(genLabel(gen), agent, p);
        bytes[] memory calls = new bytes[](keys.length);
        for (uint256 i = 0; i < keys.length; i++) {
            calls[i] = _setText(n, keys[i], vals[i]);
        }
        IPermissionedResolver(agentResolver(operator, p, agent)).multicall(calls);
    }

    // =========================================================================================
    // Prune (2 tx): burn the subname, then unlink its record. Verified on a Sepolia fork
    // (test/EnsFleetFork.t.sol, test_prune_unregisterAloneVsUnlink):
    //
    //   unregister alone       UR still returns every old text record and addr(60). The registry
    //                          walk stops at <agent>.<P>.eth, whose resolver is this same
    //                          PermissionedResolver; it answers ENSIP-10 resolve(name, ...) by the
    //                          full name's namehash, so g<N>'s record is still found.
    //   unlink alone           UR returns "" / empty addr, but the registry still lists g<N> as live.
    //   unregister + unlink    UR returns "" and empty addr (viem: null). Siblings untouched.
    //
    // linkToRecord(name, 0) points the name at the DEFAULT record (the record of the root name
    // 0x00). Never write records for name 0x00 on an agent resolver, or every pruned name shows them.
    // The old record stays in storage; it is unreachable, not erased.
    // =========================================================================================
    function prune(address operator, string memory p, string memory agent, uint256 gen) internal {
        unregisterGeneration(operator, p, agent, gen);
        unlinkGeneration(operator, p, agent, gen);
    }

    function unregisterGeneration(address operator, string memory p, string memory agent, uint256 gen) internal {
        IUserRegistry reg = IUserRegistry(agentRegistry(operator, p, agent));
        reg.unregister(reg.findTokenId(genLabel(gen)));
    }

    function unlinkGeneration(address operator, string memory p, string memory agent, uint256 gen) internal {
        IPermissionedResolver(agentResolver(operator, p, agent)).linkToRecord(dns3(genLabel(gen), agent, p), 0);
    }

    // ---- reads (what the leaderboard page does, via ENS's own resolution path) -------------
    function resolveText(bytes memory dnsName, string memory key) internal view returns (bool ok, string memory v) {
        bytes memory inner = abi.encodeWithSelector(bytes4(0x59d1d43c), namehash(dnsName), key);
        bytes memory out;
        (ok, out) = UNIVERSAL_RESOLVER.staticcall(abi.encodeCall(IUniversalResolver.resolve, (dnsName, inner)));
        if (!ok) return (false, "");
        (bytes memory answer,) = abi.decode(out, (bytes, address));
        v = abi.decode(answer, (string));
    }

    /// @dev addr(node, 60) through the universal resolver; returns address(0) when empty or unresolvable
    function resolveAddr(bytes memory dnsName) internal view returns (bool ok, address a) {
        bytes memory inner = abi.encodeWithSelector(bytes4(0xf1cb7e06), namehash(dnsName), COIN_TYPE_ETH);
        bytes memory out;
        (ok, out) = UNIVERSAL_RESOLVER.staticcall(abi.encodeCall(IUniversalResolver.resolve, (dnsName, inner)));
        if (!ok) return (false, address(0));
        (bytes memory answer,) = abi.decode(out, (bytes, address));
        bytes memory raw = abi.decode(answer, (bytes));
        if (raw.length == 20) a = address(bytes20(raw));
    }
}

/// @notice hookpit's ENS fleet on Sepolia. One step per invocation; nothing here is idempotent.
///
///   export ENS_PARENT=hookpit OPERATOR=0x... SCORER=0x... CLAUDE_KEY=0x... CODEX_KEY=0x...
///   export ENS_SECRET=0x<32 random bytes, keep until step 2>
///   STEP=commit   forge script script/EnsFleet.s.sol --rpc-url $SEPOLIA_RPC --sender $OPERATOR
///   (wait >= 60 s, <= 1 day)
///   STEP=register ...
///   STEP=agent  AGENT=claude ...   and  STEP=agent AGENT=codex ...
///   STEP=gen AGENT=codex GEN=2 HOOK=0x... PRACTICE_BP=-98.56 BURDEN=... PARENT_NAME=g1.codex.hookpit.eth SHA=0x... ...
///   STEP=update (same vars as gen, for an existing generation)
///   STEP=prune AGENT=claude GEN=1 ...
///   STEP=show AGENT=codex GEN=2  (read-only, through the universal resolver)
///
/// Transactions: commit 4-5 (mint if short, approve, 2 proxies, commit) | register 1 |
/// agent 7 (2 proxies, register, setParent, 3 setter grants) | gen 2 | update 1 | prune 2.
///
/// Dry-run only by default. Add --broadcast --skip-simulation --account <keystore> to send.
/// Fork-tested (test/EnsFleetFork.t.sol); never sent to a live network.
contract EnsFleet is Script {
    function run() external {
        string memory step = vm.envString("STEP");
        string memory p = vm.envOr("ENS_PARENT", string("hookpit"));
        address op = vm.envAddress("OPERATOR");
        uint64 duration = uint64(vm.envOr("ENS_DURATION", uint256(365 days)));
        // subnames expire with <P>.eth itself (0 before the parent is registered; unused then)
        uint64 subExpiry = IUserRegistry(EnsFleetLib.ETH_REGISTRY).findExpiry(p);
        string memory web = vm.envOr("WEB_URL", string("https://hookpit.example/leaderboard"));

        console2.log("fleet registry", EnsFleetLib.fleetRegistry(op, p));
        console2.log("fleet resolver", EnsFleetLib.fleetResolver(op, p));

        bytes32 h = keccak256(bytes(step));
        vm.startBroadcast(op);
        if (h == keccak256("commit")) {
            bytes32 c = EnsFleetLib.setupCommit(
                op,
                p,
                vm.envBytes32("ENS_SECRET"),
                duration,
                vm.envOr(
                    "FLEET_CONTEXT",
                    string("hookpit: AI agents evolve Uniswap v4 hooks; one subname per agent and per generation.")
                ),
                web
            );
            console2.logBytes32(c);
        } else if (h == keccak256("register")) {
            EnsFleetLib.registerParent(op, p, vm.envBytes32("ENS_SECRET"), duration);
        } else if (h == keccak256("agent")) {
            string memory agent = vm.envString("AGENT");
            EnsFleetLib.spawnAgent(
                op,
                p,
                agent,
                vm.envOr(string.concat(_upper(agent), "_KEY"), op),
                vm.envOr("SCORER", address(0)),
                vm.envOr("AGENT_CONTEXT", string.concat("hookpit agent ", agent, ": writes Uniswap v4 hooks.")),
                web,
                subExpiry
            );
        } else if (h == keccak256("gen")) {
            EnsFleetLib.spawnGeneration(op, p, _genFromEnv(), subExpiry);
        } else if (h == keccak256("update")) {
            EnsFleetLib.writeGeneration(op, p, _genFromEnv());
        } else if (h == keccak256("note")) {
            string[] memory keys = new string[](2);
            string[] memory vals = new string[](2);
            (keys[0], vals[0]) = ("hookpit.exam", vm.envString("EXAM_NOTE"));
            (keys[1], vals[1]) = ("hookpit.launch", vm.envString("LAUNCH_NOTE"));
            EnsFleetLib.noteGeneration(op, p, vm.envString("AGENT"), vm.envUint("GEN"), keys, vals);
        } else if (h == keccak256("prune")) {
            EnsFleetLib.prune(op, p, vm.envString("AGENT"), vm.envUint("GEN"));
        } else if (h == keccak256("show")) {
            // read-only
        } else {
            revert("STEP: commit | register | agent | gen | update | note | prune | show");
        }
        vm.stopBroadcast();

        if (h == keccak256("show") || h == keccak256("gen") || h == keccak256("update")) {
            bytes memory n = EnsFleetLib.dns3(EnsFleetLib.genLabel(vm.envUint("GEN")), vm.envString("AGENT"), p);
            (bool ok, string memory v) = EnsFleetLib.resolveText(n, EnsFleetLib.K_PRACTICE);
            console2.log("resolves", ok);
            console2.log("practice_bp", v);
        }
    }

    function _genFromEnv() internal view returns (GenRecord memory r) {
        r.agent = vm.envString("AGENT");
        r.gen = vm.envUint("GEN");
        r.hook = vm.envAddress("HOOK");
        r.practiceBp = vm.envString("PRACTICE_BP");
        r.burden = vm.envOr("BURDEN", string(""));
        r.parentName = vm.envOr("PARENT_NAME", string(""));
        r.sourceSha256 = vm.envString("SHA");
    }

    /// @dev returns a COPY: bytes(s) aliases s, and upper-casing in place turned AGENT=claude
    ///      into the label "CLAUDE" (the registry accepts it; nothing normalises labels on chain)
    function _upper(string memory s) internal pure returns (string memory) {
        bytes memory b = bytes(string.concat(s));
        for (uint256 i; i < b.length; ++i) {
            if (b[i] >= 0x61 && b[i] <= 0x7a) b[i] = bytes1(uint8(b[i]) - 32);
        }
        return string(b);
    }
}
