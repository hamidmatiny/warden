import { beforeEach, describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import { nextTick } from 'vue'
import { toVisGraph } from '../../graph/toVisGraph.js'

const { Network } = vi.hoisted(() => ({
  Network: vi.fn(() => ({ setData: vi.fn(), destroy: vi.fn() })),
}))

vi.mock('vis-network/standalone', () => ({ Network }))

import BlastRadiusGraph from '../BlastRadiusGraph.vue'

const nodes = [
  { id: 'asset:1', type: 'asset', label: 'payments-api', kind: 'service' },
  { id: 'dep:1', type: 'dependency', label: 'log4j-core@2.14.1' },
  { id: 'vuln:CVE-2021-44228', type: 'vulnerability', label: 'CVE-2021-44228', severity: 'critical' },
]

const edges = [
  { from: 'asset:1', to: 'dep:1', type: 'DEPENDS_ON' },
  { from: 'dep:1', to: 'vuln:CVE-2021-44228', type: 'AFFECTED_BY' },
  { from: 'asset:2', to: 'asset:1', type: 'CALLS' },
]

describe('BlastRadiusGraph', () => {
  beforeEach(() => {
    Network.mockClear()
  })

  it('maps contract nodes/edges into vis-network data, synthesizing missing nodes', () => {
    const graph = toVisGraph({ nodes, edges })
    expect(graph.nodes.map((node) => node.id)).toEqual([
      'asset:1',
      'dep:1',
      'vuln:CVE-2021-44228',
      'asset:2',
    ])
    expect(graph.edges).toEqual([
      expect.objectContaining({ from: 'asset:1', to: 'dep:1', label: 'DEPENDS_ON', arrows: 'to' }),
      expect.objectContaining({ from: 'dep:1', to: 'vuln:CVE-2021-44228', label: 'AFFECTED_BY' }),
      expect.objectContaining({ from: 'asset:2', to: 'asset:1', label: 'CALLS' }),
    ])
  })

  it('constructs vis-network with the mapped nodes and edges', async () => {
    mount(BlastRadiusGraph, { props: { nodes, edges } })
    await nextTick()

    expect(Network).toHaveBeenCalledTimes(1)
    const [, data] = Network.mock.calls[0]
    expect(data.nodes.map((node) => node.id)).toContain('asset:1')
    expect(data.nodes.map((node) => node.id)).toContain('dep:1')
    expect(data.edges.map((edge) => edge.label)).toEqual(['DEPENDS_ON', 'AFFECTED_BY', 'CALLS'])
  })
})
