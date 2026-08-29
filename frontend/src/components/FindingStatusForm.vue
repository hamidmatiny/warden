<script setup>
defineProps({
  status: { type: String, default: 'open' },
  disabled: { type: Boolean, default: false },
})

const emit = defineEmits(['update'])

const options = [
  { value: 'open', label: 'Reopen' },
  { value: 'remediated', label: 'Mark remediated' },
  { value: 'accepted_risk', label: 'Accept risk' },
]

function choose(next) {
  emit('update', next)
}
</script>

<template>
  <div class="btn-row" data-testid="status-form">
    <button
      v-for="option in options"
      :key="option.value"
      type="button"
      class="btn"
      :class="{ active: status === option.value }"
      :data-testid="`status-${option.value}`"
      :disabled="disabled || status === option.value"
      @click="choose(option.value)"
    >
      {{ option.label }}
    </button>
  </div>
</template>
