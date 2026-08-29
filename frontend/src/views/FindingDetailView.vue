<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { getFinding, patchFinding } from '../api/findings.js'
import FindingStatusForm from '../components/FindingStatusForm.vue'

const route = useRoute()
const router = useRouter()
const finding = ref(null)
const error = ref('')
const pending = ref(false)

const blastPath = computed(() => `/findings/${route.params.id}/blast-radius`)

async function load() {
  error.value = ''
  try {
    finding.value = await getFinding(route.params.id)
  } catch (err) {
    error.value = err.message || 'Finding not found'
    finding.value = null
  }
}

async function onStatus(status) {
  if (!finding.value) return
  pending.value = true
  error.value = ''
  try {
    finding.value = await patchFinding(finding.value.id, status)
  } catch (err) {
    error.value = err.message || 'Status update failed'
  } finally {
    pending.value = false
  }
}

onMounted(load)
watch(() => route.params.id, load)
</script>

<template>
  <section>
    <div class="page-head">
      <div>
        <p><a href="#" @click.prevent="router.push('/findings')">← Findings</a></p>
        <h1>Finding {{ route.params.id }}</h1>
      </div>
      <router-link v-if="finding" class="btn primary" :to="blastPath">Blast radius</router-link>
    </div>
    <p v-if="error" class="banner error">{{ error }}</p>
    <article v-if="finding" class="card" data-testid="finding-detail">
      <dl class="detail-grid">
        <div>
          <dt>id</dt>
          <dd>{{ finding.id }}</dd>
        </div>
        <div>
          <dt>cve_id</dt>
          <dd>
            <a :href="finding.source" target="_blank" rel="noreferrer">{{ finding.cve_id }}</a>
          </dd>
        </div>
        <div>
          <dt>severity</dt>
          <dd><span class="badge" :class="finding.severity">{{ finding.severity }}</span></dd>
        </div>
        <div>
          <dt>status</dt>
          <dd><span class="badge" :class="finding.status">{{ finding.status }}</span></dd>
        </div>
        <div>
          <dt>first_detected_at</dt>
          <dd>{{ finding.first_detected_at }}</dd>
        </div>
        <div>
          <dt>last_seen_at</dt>
          <dd>{{ finding.last_seen_at }}</dd>
        </div>
        <div>
          <dt>resolved_at</dt>
          <dd>{{ finding.resolved_at || '—' }}</dd>
        </div>
        <div>
          <dt>source</dt>
          <dd>
            <a :href="finding.source" target="_blank" rel="noreferrer">{{ finding.source }}</a>
          </dd>
        </div>
        <div>
          <dt>asset.id</dt>
          <dd>{{ finding.asset?.id }}</dd>
        </div>
        <div>
          <dt>asset.name</dt>
          <dd>{{ finding.asset?.name }}</dd>
        </div>
        <div>
          <dt>asset.kind</dt>
          <dd>{{ finding.asset?.kind }}</dd>
        </div>
        <div>
          <dt>dependency.id</dt>
          <dd>{{ finding.dependency?.id }}</dd>
        </div>
        <div>
          <dt>dependency.name</dt>
          <dd>{{ finding.dependency?.name }}</dd>
        </div>
        <div>
          <dt>dependency.version</dt>
          <dd>{{ finding.dependency?.version }}</dd>
        </div>
        <div>
          <dt>dependency.package_type</dt>
          <dd>{{ finding.dependency?.package_type }}</dd>
        </div>
        <div>
          <dt>dependency.purl</dt>
          <dd>{{ finding.dependency?.purl }}</dd>
        </div>
      </dl>
      <p class="description">{{ finding.description }}</p>
      <h2>Update status</h2>
      <FindingStatusForm :status="finding.status" :disabled="pending" @update="onStatus" />
    </article>
  </section>
</template>
