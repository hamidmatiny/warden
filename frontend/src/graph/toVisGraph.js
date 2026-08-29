function inferType(id) {
  if (String(id).startsWith('asset:')) return 'asset'
  if (String(id).startsWith('dep:')) return 'dependency'
  if (String(id).startsWith('vuln:')) return 'vulnerability'
  return 'unknown'
}

export function toVisGraph(payload = {}) {
  const nodes = new Map()

  for (const node of payload.nodes || []) {
    nodes.set(node.id, {
      id: node.id,
      label: node.label,
      group: node.type,
      title: [node.type, node.kind, node.severity].filter(Boolean).join(' · '),
    })
  }

  const edges = (payload.edges || []).map((edge, index) => {
    if (!nodes.has(edge.from)) {
      nodes.set(edge.from, { id: edge.from, label: edge.from, group: inferType(edge.from) })
    }
    if (!nodes.has(edge.to)) {
      nodes.set(edge.to, { id: edge.to, label: edge.to, group: inferType(edge.to) })
    }
    return {
      id: `e-${index}-${edge.from}-${edge.to}`,
      from: edge.from,
      to: edge.to,
      label: edge.type,
      arrows: 'to',
    }
  })

  return { nodes: [...nodes.values()], edges }
}
