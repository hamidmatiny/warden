<script setup>
import { onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { listFindings } from '../api/findings.js'
import FindingFilters from '../components/FindingFilters.vue'
import FindingsTable from '../components/FindingsTable.vue'

const router = useRouter()
const findings = ref([])
const meta = reactive({ total: 0, page: 1, per_page: 25 })
const filters = reactive({
  severity: '',
  status: '',
  asset_id: '',
  cve_id: '',
  q: '',
  page: 1,
  per_page: 25,
})
const error = ref('')
const loading = ref(false)

async function load() {
  loading.value = true
  error.value = ''
  try {
    const body = await listFindings(filters)
    findings.value = body.data || []
    meta.total = body.meta?.total ?? findings.value.length
    meta.page = body.meta?.page ?? filters.page
    meta.per_page = body.meta?.per_page ?? filters.per_page
  } catch (err) {
    error.value = err.message || 'Failed to load findings'
    findings.value = []
  } finally {
    loading.value = false
  }
}

function onFilterChange(next) {
  Object.assign(filters, next, { page: 1 })
  load()
}

function openFinding(row) {
  router.push(`/findings/${row.id}`)
}

function changePage(delta) {
  const next = meta.page + delta
  const last = Math.max(1, Math.ceil(meta.total / meta.per_page))
  if (next < 1 || next > last) return
  filters.page = next
  load()
}

onMounted(load)
</script>

<template>
  <section>
    <div class="page-head">
      <div>
        <h1>Findings</h1>
        <p>Filter the Elasticsearch-backed list. Query params match the v1 contract.</p>
      </div>
    </div>
    <FindingFilters @change="onFilterChange" />
    <p v-if="error" class="banner error">{{ error }}</p>
    <div class="card">
      <FindingsTable :findings="findings" @select="openFinding" />
      <div class="pager">
        <span>{{ loading ? 'Loading…' : `${meta.total} result${meta.total === 1 ? '' : 's'}` }}</span>
        <div class="btn-row">
          <button class="btn" type="button" :disabled="meta.page <= 1" @click="changePage(-1)">Previous</button>
          <button
            class="btn"
            type="button"
            :disabled="meta.page * meta.per_page >= meta.total"
            @click="changePage(1)"
          >
            Next
          </button>
        </div>
      </div>
    </div>
  </section>
</template>
