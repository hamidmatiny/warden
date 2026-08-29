import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import { buildFindingsQuery } from '../../api/findings.js'
import FindingFilters from '../FindingFilters.vue'

describe('FindingFilters', () => {
  it('emits a query object when severity and status change', async () => {
    const wrapper = mount(FindingFilters)

    await wrapper.get('[data-testid="filter-severity"]').setValue('critical')
    await wrapper.get('[data-testid="filter-status"]').setValue('open')
    await wrapper.get('[data-testid="filter-cve"]').setValue('CVE-2021-44228')

    const last = wrapper.emitted('change').at(-1)[0]
    expect(last).toEqual({
      severity: 'critical',
      status: 'open',
      asset_id: '',
      cve_id: 'CVE-2021-44228',
      q: '',
    })
  })

  it('builds the list endpoint query string from those filters', () => {
    expect(
      buildFindingsQuery({
        severity: 'critical',
        status: 'open',
        asset_id: '1',
        cve_id: 'CVE-2021-44228',
        q: 'log4j',
        page: 2,
        per_page: 25,
      }),
    ).toBe(
      '/api/v1/findings?severity=critical&status=open&asset_id=1&cve_id=CVE-2021-44228&q=log4j&page=2&per_page=25',
    )
    expect(buildFindingsQuery({ severity: '', q: '  ' })).toBe('/api/v1/findings')
  })
})
