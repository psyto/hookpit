// Read hookpit's ENS records on Sepolia the way any reader does: through the default
// universal resolver (viem's sepolia default, 0xeEeE...EeEe), no knowledge of our registries.
//
//   npm i viem
//   SEPOLIA_RPC=https://ethereum-sepolia-rpc.publicnode.com node read.mjs g1.claude.hookpit.eth g2.codex.hookpit.eth
//
// A pruned (unregistered + unlinked) name comes back with every field null.
import { createPublicClient, http } from 'viem'
import { sepolia } from 'viem/chains'
import { normalize } from 'viem/ens'

export const UNIVERSAL_RESOLVER = '0xeEeEEEeE14D718C2B47D9923Deab1335E144EeEe'
export const KEYS = [
  'agent-context',
  'agent-endpoint[web]',
  'hookpit.generation',
  'hookpit.hook',
  'hookpit.practice_bp',
  'hookpit.burden',
  'hookpit.parent',
  'hookpit.source_sha256',
  'hookpit.status',
]

export function makeClient(rpc = process.env.SEPOLIA_RPC ?? 'https://ethereum-sepolia-rpc.publicnode.com') {
  return createPublicClient({ chain: sepolia, transport: http(rpc), batch: { multicall: true } })
}

export async function readNames(names, client = makeClient()) {
  const chainId = await client.getChainId()
  if (chainId !== sepolia.id) throw new Error(`expected Sepolia (${sepolia.id}), RPC is chain ${chainId}`)
  const opts = { universalResolverAddress: UNIVERSAL_RESOLVER }
  return Promise.all(
    names.map(async (raw) => {
      const name = normalize(raw)
      const [addr, ...texts] = await Promise.all([
        client.getEnsAddress({ name, ...opts }).catch(() => null),
        ...KEYS.map((key) => client.getEnsText({ name, key, ...opts }).catch(() => null)),
      ])
      const records = Object.fromEntries(KEYS.map((k, i) => [k, texts[i] || null]))
      return { name, addr: addr ?? null, records, resolves: addr != null || texts.some(Boolean) }
    }),
  )
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const names = process.argv.slice(2)
  if (names.length === 0) {
    console.error('usage: node read.mjs <name> [<name> ...]')
    process.exit(2)
  }
  console.log(JSON.stringify(await readNames(names), null, 2))
}
