import { createRouter, createWebHistory, type RouteRecordRaw } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import type { SysMenu } from '@/types/api'

const viewModules = import.meta.glob('../views/**/*.vue')

function resolveView(component: string) {
  const key = `../views/${component}.vue`
  return viewModules[key] || (() => import('@/views/error/NotFound.vue'))
}

function buildDynamicRoutes(menus: SysMenu[]): RouteRecordRaw[] {
  const result: RouteRecordRaw[] = []
  const walk = (items: SysMenu[]) => {
    for (const item of items) {
      if (item.type === 2 && item.path && item.component) {
        result.push({
          path: item.path,
          name: `menu_${item.id}`,
          component: resolveView(item.component),
          meta: { title: item.title, icon: item.icon },
        })
      }
      if (item.children?.length) {
        walk(item.children)
      }
    }
  }
  walk(menus)
  return result
}

const router = createRouter({
  history: createWebHistory(),
  routes: [
    {
      path: '/login',
      name: 'Login',
      component: () => import('@/views/login/LoginView.vue'),
    },
    {
      path: '/',
      name: 'Layout',
      component: () => import('@/layouts/AdminLayout.vue'),
      redirect: '/dashboard',
      children: [],
    },
    {
      path: '/:pathMatch(.*)*',
      name: 'NotFound',
      component: () => import('@/views/error/NotFound.vue'),
    },
  ],
})

router.beforeEach(async (to, _from, next) => {
  const auth = useAuthStore()
  if (to.path === '/login') {
    if (auth.token) return next('/')
    return next()
  }
  if (!auth.token) {
    return next('/login')
  }
  if (!auth.routesLoaded) {
    try {
      const profile = await auth.fetchProfile()
      const dynamicRoutes = buildDynamicRoutes(profile.menus || [])
      for (const route of dynamicRoutes) {
        router.addRoute('Layout', route)
      }
      auth.routesLoaded = true
      return next({ path: to.fullPath, replace: true })
    } catch {
      auth.logout()
      return next('/login')
    }
  }
  return next()
})

export default router
