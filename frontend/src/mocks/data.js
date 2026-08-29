function finding({
  id,
  status,
  first_detected_at,
  last_seen_at,
  resolved_at = null,
  severity,
  cve_id,
  description,
  source,
  asset,
  dependency,
}) {
  return {
    id,
    status,
    first_detected_at,
    last_seen_at,
    resolved_at,
    severity,
    cve_id,
    description,
    source,
    asset,
    dependency,
  }
}

export function createSeed() {
  const findings = [
    finding({
      id: 1,
      status: 'open',
      first_detected_at: '2021-12-10T00:00:00Z',
      last_seen_at: '2026-08-29T00:00:00Z',
      resolved_at: null,
      severity: 'critical',
      cve_id: 'CVE-2021-44228',
      description:
        'Apache Log4j2 JNDI features do not protect against attacker-controlled LDAP and other JNDI related endpoints (Log4Shell).',
      source: 'https://nvd.nist.gov/vuln/detail/CVE-2021-44228',
      asset: { id: 1, name: 'payments-api', kind: 'service' },
      dependency: {
        id: 1,
        name: 'log4j-core',
        version: '2.14.1',
        package_type: 'java-archive',
        purl: 'pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1',
      },
    }),
    finding({
      id: 2,
      status: 'open',
      first_detected_at: '2022-03-31T00:00:00Z',
      last_seen_at: '2026-08-29T00:00:00Z',
      resolved_at: null,
      severity: 'critical',
      cve_id: 'CVE-2022-22965',
      description:
        'Spring MVC / Spring WebFlux applications on JDK 9+ may be vulnerable to remote code execution via data binding (Spring4Shell).',
      source: 'https://nvd.nist.gov/vuln/detail/CVE-2022-22965',
      asset: { id: 2, name: 'checkout-web', kind: 'service' },
      dependency: {
        id: 2,
        name: 'spring-webmvc',
        version: '5.3.17',
        package_type: 'java-archive',
        purl: 'pkg:maven/org.springframework/spring-webmvc@5.3.17',
      },
    }),
    finding({
      id: 3,
      status: 'open',
      first_detected_at: '2023-10-11T00:00:00Z',
      last_seen_at: '2026-08-29T00:00:00Z',
      resolved_at: null,
      severity: 'high',
      cve_id: 'CVE-2023-38545',
      description: 'Heap-based buffer overflow in the SOCKS5 proxy handshake in curl / libcurl.',
      source: 'https://nvd.nist.gov/vuln/detail/CVE-2023-38545',
      asset: { id: 3, name: 'edge-proxy', kind: 'host' },
      dependency: {
        id: 3,
        name: 'curl',
        version: '8.3.0',
        package_type: 'deb',
        purl: 'pkg:deb/debian/curl@8.3.0',
      },
    }),
    finding({
      id: 4,
      status: 'remediated',
      first_detected_at: '2021-12-11T00:00:00Z',
      last_seen_at: '2026-01-15T00:00:00Z',
      resolved_at: '2026-01-15T00:00:00Z',
      severity: 'critical',
      cve_id: 'CVE-2021-44228',
      description:
        'Apache Log4j2 JNDI features do not protect against attacker-controlled LDAP and other JNDI related endpoints (Log4Shell).',
      source: 'https://nvd.nist.gov/vuln/detail/CVE-2021-44228',
      asset: { id: 6, name: 'legacy-batch', kind: 'repo' },
      dependency: {
        id: 4,
        name: 'log4j-core',
        version: '2.14.1',
        package_type: 'java-archive',
        purl: 'pkg:maven/org.apache.logging.log4j/log4j-core@2.14.1',
      },
    }),
    finding({
      id: 5,
      status: 'accepted_risk',
      first_detected_at: '2023-10-12T00:00:00Z',
      last_seen_at: '2026-08-29T00:00:00Z',
      resolved_at: '2026-08-01T00:00:00Z',
      severity: 'high',
      cve_id: 'CVE-2023-38545',
      description: 'Heap-based buffer overflow in the SOCKS5 proxy handshake in curl / libcurl.',
      source: 'https://nvd.nist.gov/vuln/detail/CVE-2023-38545',
      asset: { id: 1, name: 'payments-api', kind: 'service' },
      dependency: {
        id: 5,
        name: 'curl',
        version: '8.3.0',
        package_type: 'deb',
        purl: 'pkg:deb/debian/curl@8.3.0',
      },
    }),
  ]

  const graphs = {
    1: {
      asset: { id: 1, name: 'payments-api', kind: 'service' },
      nodes: [
        { id: 'asset:1', type: 'asset', label: 'payments-api', kind: 'service' },
        { id: 'asset:4', type: 'asset', label: 'checkout-bff', kind: 'service' },
        { id: 'asset:5', type: 'asset', label: 'mobile-gateway', kind: 'service' },
        { id: 'dep:1', type: 'dependency', label: 'log4j-core@2.14.1' },
        { id: 'dep:5', type: 'dependency', label: 'curl@8.3.0' },
        { id: 'vuln:CVE-2021-44228', type: 'vulnerability', label: 'CVE-2021-44228', severity: 'critical' },
        { id: 'vuln:CVE-2023-38545', type: 'vulnerability', label: 'CVE-2023-38545', severity: 'high' },
      ],
      edges: [
        { from: 'asset:1', to: 'dep:1', type: 'DEPENDS_ON' },
        { from: 'dep:1', to: 'vuln:CVE-2021-44228', type: 'AFFECTED_BY' },
        { from: 'asset:1', to: 'dep:5', type: 'DEPENDS_ON' },
        { from: 'dep:5', to: 'vuln:CVE-2023-38545', type: 'AFFECTED_BY' },
        { from: 'asset:4', to: 'asset:1', type: 'CALLS' },
        { from: 'asset:5', to: 'asset:4', type: 'CALLS' },
      ],
    },
    2: {
      asset: { id: 2, name: 'checkout-web', kind: 'service' },
      nodes: [
        { id: 'asset:2', type: 'asset', label: 'checkout-web', kind: 'service' },
        { id: 'asset:5', type: 'asset', label: 'mobile-gateway', kind: 'service' },
        { id: 'dep:2', type: 'dependency', label: 'spring-webmvc@5.3.17' },
        { id: 'vuln:CVE-2022-22965', type: 'vulnerability', label: 'CVE-2022-22965', severity: 'critical' },
      ],
      edges: [
        { from: 'asset:2', to: 'dep:2', type: 'DEPENDS_ON' },
        { from: 'dep:2', to: 'vuln:CVE-2022-22965', type: 'AFFECTED_BY' },
        { from: 'asset:5', to: 'asset:2', type: 'CALLS' },
      ],
    },
    3: {
      asset: { id: 3, name: 'edge-proxy', kind: 'host' },
      nodes: [
        { id: 'asset:3', type: 'asset', label: 'edge-proxy', kind: 'host' },
        { id: 'asset:2', type: 'asset', label: 'checkout-web', kind: 'service' },
        { id: 'asset:1', type: 'asset', label: 'payments-api', kind: 'service' },
        { id: 'dep:3', type: 'dependency', label: 'curl@8.3.0' },
        { id: 'vuln:CVE-2023-38545', type: 'vulnerability', label: 'CVE-2023-38545', severity: 'high' },
      ],
      edges: [
        { from: 'asset:3', to: 'dep:3', type: 'DEPENDS_ON' },
        { from: 'dep:3', to: 'vuln:CVE-2023-38545', type: 'AFFECTED_BY' },
        { from: 'asset:2', to: 'asset:3', type: 'CALLS' },
        { from: 'asset:1', to: 'asset:3', type: 'CALLS' },
      ],
    },
    6: {
      asset: { id: 6, name: 'legacy-batch', kind: 'repo' },
      nodes: [
        { id: 'asset:6', type: 'asset', label: 'legacy-batch', kind: 'repo' },
        { id: 'asset:1', type: 'asset', label: 'payments-api', kind: 'service' },
        { id: 'dep:4', type: 'dependency', label: 'log4j-core@2.14.1' },
        { id: 'vuln:CVE-2021-44228', type: 'vulnerability', label: 'CVE-2021-44228', severity: 'critical' },
      ],
      edges: [
        { from: 'asset:6', to: 'dep:4', type: 'DEPENDS_ON' },
        { from: 'dep:4', to: 'vuln:CVE-2021-44228', type: 'AFFECTED_BY' },
        { from: 'asset:1', to: 'asset:6', type: 'CALLS' },
      ],
    },
  }

  return {
    users: [{ email: 'op@example.com' }],
    findings,
    graphs,
  }
}

export function cloneFinding(row) {
  return JSON.parse(JSON.stringify(row))
}

export function filterGraphByDependency(graph, dependencyId) {
  if (dependencyId === undefined || dependencyId === null || String(dependencyId) === '') {
    return graph
  }

  const depNodeId = `dep:${dependencyId}`
  const depExists = graph.nodes.some((node) => node.id === depNodeId)
  if (!depExists) return null

  const keep = new Set([`asset:${graph.asset.id}`, depNodeId])
  const edges = []

  for (const edge of graph.edges) {
    if (edge.from === depNodeId || edge.to === depNodeId) {
      edges.push(edge)
      keep.add(edge.from)
      keep.add(edge.to)
    }
    if (edge.type === 'CALLS' && edge.to === `asset:${graph.asset.id}`) {
      edges.push(edge)
      keep.add(edge.from)
      keep.add(edge.to)
    }
  }

  // include one hop of CALLS into callers already kept
  for (const edge of graph.edges) {
    if (edge.type === 'CALLS' && keep.has(edge.to) && !edges.includes(edge)) {
      edges.push(edge)
      keep.add(edge.from)
    }
  }

  return {
    asset: graph.asset,
    nodes: graph.nodes.filter((node) => keep.has(node.id)),
    edges,
  }
}
