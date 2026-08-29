<script setup>
import { reactive, watch } from 'vue'

const emit = defineEmits(['change'])

const filters = reactive({
  severity: '',
  status: '',
  asset_id: '',
  cve_id: '',
  q: '',
})

watch(
  filters,
  () => {
    emit('change', { ...filters })
  },
  { deep: true },
)

defineExpose({ filters })
</script>

<template>
  <form class="filters card" @submit.prevent>
    <div class="field">
      <label for="filter-severity">Severity</label>
      <select id="filter-severity" data-testid="filter-severity" v-model="filters.severity">
        <option value="">All</option>
        <option value="critical">critical</option>
        <option value="high">high</option>
        <option value="medium">medium</option>
        <option value="low">low</option>
        <option value="negligible">negligible</option>
        <option value="unknown">unknown</option>
      </select>
    </div>
    <div class="field">
      <label for="filter-status">Status</label>
      <select id="filter-status" data-testid="filter-status" v-model="filters.status">
        <option value="">All</option>
        <option value="open">open</option>
        <option value="remediated">remediated</option>
        <option value="accepted_risk">accepted_risk</option>
      </select>
    </div>
    <div class="field">
      <label for="filter-asset">Asset ID</label>
      <input id="filter-asset" data-testid="filter-asset" v-model="filters.asset_id" type="text" />
    </div>
    <div class="field">
      <label for="filter-cve">CVE</label>
      <input id="filter-cve" data-testid="filter-cve" v-model="filters.cve_id" type="text" placeholder="CVE-2021-44228" />
    </div>
    <div class="field">
      <label for="filter-q">Search</label>
      <input id="filter-q" data-testid="filter-q" v-model="filters.q" type="search" placeholder="package, CVE, asset" />
    </div>
  </form>
</template>
