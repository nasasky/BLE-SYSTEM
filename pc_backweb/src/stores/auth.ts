import { defineStore } from 'pinia'
import { ref } from 'vue'
import { authApi } from '@/api/admin'
import type { SysMenu, SysUser, Tenant } from '@/types/api'

export const useAuthStore = defineStore('auth', () => {
  const token = ref<string>(localStorage.getItem('admin_token') || '')
  const user = ref<SysUser | null>(null)
  const tenant = ref<Tenant | null>(null)
  const menus = ref<SysMenu[]>([])
  const permissions = ref<string[]>([])
  const routesLoaded = ref(false)

  function setToken(val: string) {
    token.value = val
    localStorage.setItem('admin_token', val)
  }

  async function fetchProfile() {
    const data = await authApi.profile()
    user.value = data.user
    tenant.value = data.tenant
    menus.value = data.menus || []
    permissions.value = data.permissions || []
    return data
  }

  function hasPerm(code: string): boolean {
    if (user.value?.is_platform) return true
    return permissions.value.includes(code)
  }

  function logout() {
    token.value = ''
    user.value = null
    tenant.value = null
    menus.value = []
    permissions.value = []
    routesLoaded.value = false
    localStorage.removeItem('admin_token')
  }

  return {
    token,
    user,
    tenant,
    menus,
    permissions,
    routesLoaded,
    setToken,
    fetchProfile,
    hasPerm,
    logout,
  }
})
