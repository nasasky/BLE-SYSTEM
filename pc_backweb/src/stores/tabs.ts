import { defineStore } from 'pinia'
import { ref } from 'vue'

export interface NavTab {
  path: string
  title: string
  closable: boolean
}

export const useTabsStore = defineStore('tabs', () => {
  const tabs = ref<NavTab[]>([
    { path: '/dashboard', title: '实时监控', closable: false },
  ])

  function addTab(path: string, title: string) {
    if (!path || path === '/login' || path === '/') return
    if (tabs.value.some((t) => t.path === path)) return
    tabs.value.push({
      path,
      title: title || path,
      closable: path !== '/dashboard',
    })
  }

  function removeTab(path: string): string | null {
    const idx = tabs.value.findIndex((t) => t.path === path)
    if (idx === -1) return null
    const wasLast = idx === tabs.value.length - 1
    tabs.value.splice(idx, 1)
    if (tabs.value.length === 0) {
      tabs.value.push({ path: '/dashboard', title: '实时监控', closable: false })
      return '/dashboard'
    }
    const nextTab = wasLast ? tabs.value[idx - 1] : tabs.value[idx]
    return nextTab ? nextTab.path : '/dashboard'
  }

  function reset() {
    tabs.value = [{ path: '/dashboard', title: '实时监控', closable: false }]
  }

  return { tabs, addTab, removeTab, reset }
})
