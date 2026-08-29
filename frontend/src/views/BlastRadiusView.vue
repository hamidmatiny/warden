<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { getFinding } from '../api/findings.js'
import { getBlastRadius } from '../api/blastRadius.js'
import BlastRadiusGraph from '../components/BlastRadiusGraph.vue'

const route = useRoute()
const router = useRouter()
const finding = ref(null)
const graph = ref({ asset: null, nodes: [], edges: [] })
const error = ref('')
const loading = ref(false)

const title = computed(() => {
  const asset = graph.value.asset?.name || finding.value?.asset?.name || 'asset'
  return `Blast radius · ${asset}`
})

async function load() {
  loading.value = true
  error.value = ''
  try {
    finding.value = await getFinding(route.params.id)
    graph.value = await getBlastRadius(finding.value.asset.id, finding.value.dependency.id)
  } catch (err) {
    error.value = err.message || 'Failed to load blast radius'
    graph.value = { asset: null, nodes: [], edges: [] }
  } finally {
    loading.value = false
  }
}

onMounted(load)
watch(() => route.params.id, load)
</script>

<template>
  <section>
    <div class="page-head">
      <div>
        <p>
          <a href="#" @click.prevent="router.push(`/findings/${route.params.id}`)">← Finding {{ route.params.id }}</a>
        </p>
        <h1>{{ title }}</h1>
        <p>
          GET /api/v1/assets/{{ finding?.asset?.id || '…' }}/blast_radius?dependency_id={{ finding?.dependency?.id || '…' }}
        </p>
      </div>
    </div>
    <p v-if="error" class="banner error">{{ error }}</p>
    <div class="card">
      <p v-if="loading" class="muted">Loading graph…</p>
      <BlastRadiusGraph :nodes="graph.nodes" :edges="graph.edges" />
      <p class="legend">
        <span><i class="swatch asset"></i>asset</span>
        <span><i class="swatch dependency"></i>dependency</span>
        <span><i class="swatch vulnerability"></i>vulnerability</span>
        <span>{{ graph.nodes.length }} nodes · {{ graph.edges.length }} edges</span>
      </p>
    </div>
  </section>
</template>
