<script setup>
defineProps({
  findings: { type: Array, default: () => [] },
})

defineEmits(['select'])
</script>

<template>
  <div class="table-wrap">
    <table class="findings" data-testid="findings-table">
      <thead>
        <tr>
          <th>id</th>
          <th>cve_id</th>
          <th>severity</th>
          <th>status</th>
          <th>asset</th>
          <th>package</th>
          <th>version</th>
        </tr>
      </thead>
      <tbody>
        <tr
          v-for="row in findings"
          :key="row.id"
          :data-testid="`finding-row-${row.id}`"
          @click="$emit('select', row)"
        >
          <td>{{ row.id }}</td>
          <td>{{ row.cve_id }}</td>
          <td><span class="badge" :class="row.severity">{{ row.severity }}</span></td>
          <td><span class="badge" :class="row.status">{{ row.status }}</span></td>
          <td>{{ row.asset?.name }}</td>
          <td>{{ row.dependency?.name }}</td>
          <td>{{ row.dependency?.version }}</td>
        </tr>
      </tbody>
    </table>
    <p v-if="!findings.length" class="empty" data-testid="findings-empty">No findings match these filters.</p>
  </div>
</template>
