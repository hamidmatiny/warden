<script setup>
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { Network } from 'vis-network/standalone'
import { toVisGraph } from '../graph/toVisGraph.js'

const props = defineProps({
  nodes: { type: Array, default: () => [] },
  edges: { type: Array, default: () => [] },
})

const el = ref(null)
let network = null

const options = {
  autoResize: true,
  interaction: { hover: true, tooltipDelay: 80 },
  physics: { stabilization: { iterations: 80 } },
  nodes: {
    font: { color: '#e8edf7', face: 'IBM Plex Sans', size: 14 },
    borderWidth: 1,
    shadow: true,
  },
  edges: {
    color: { color: '#4a5a7a' },
    font: { color: '#8b97b0', size: 11, strokeWidth: 0, align: 'middle' },
    smooth: { type: 'cubicBezier', forceDirection: 'horizontal', roundness: 0.3 },
  },
  groups: {
    asset: { color: { background: '#1d3f73', border: '#4c8dff' }, shape: 'box' },
    dependency: { color: { background: '#4a3b16', border: '#e6c36a' }, shape: 'ellipse' },
    vulnerability: { color: { background: '#5a2226', border: '#f07178' }, shape: 'diamond' },
    unknown: { color: { background: '#243049', border: '#8b97b0' }, shape: 'dot' },
  },
}

function render() {
  if (!el.value) return
  const data = toVisGraph({ nodes: props.nodes, edges: props.edges })
  if (network) {
    network.setData(data)
    return
  }
  network = new Network(el.value, data, options)
}

onMounted(render)
watch(() => [props.nodes, props.edges], render, { deep: true })
onBeforeUnmount(() => {
  if (network) network.destroy()
  network = null
})
</script>

<template>
  <div ref="el" class="blast-graph" data-testid="blast-graph" role="img" aria-label="Blast radius graph"></div>
</template>
