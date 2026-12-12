import { cacheLife } from 'next/cache'

const remote = 'https://github.com/valb-mig/passa-la.app/releases/download/data/net.bin.gz'

export async function pull() {
    'use cache'
    cacheLife('weeks')
    const res = await fetch(remote)
    if (!res.ok) throw new Error(`release data: HTTP ${res.status}`)
    return new Uint8Array(await res.arrayBuffer())
}
