import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import FindingStatusForm from '../FindingStatusForm.vue'

describe('FindingStatusForm', () => {
  it('emits a PATCH-ready status when an action is chosen', async () => {
    const wrapper = mount(FindingStatusForm, { props: { status: 'open' } })

    expect(wrapper.get('[data-testid="status-open"]').attributes('disabled')).toBeDefined()

    await wrapper.get('[data-testid="status-remediated"]').trigger('click')
    expect(wrapper.emitted('update')[0]).toEqual(['remediated'])

    await wrapper.get('[data-testid="status-accepted_risk"]').trigger('click')
    expect(wrapper.emitted('update')[1]).toEqual(['accepted_risk'])
  })

  it('can reopen a remediated finding', async () => {
    const wrapper = mount(FindingStatusForm, { props: { status: 'remediated' } })
    await wrapper.get('[data-testid="status-open"]').trigger('click')
    expect(wrapper.emitted('update')[0]).toEqual(['open'])
  })
})
