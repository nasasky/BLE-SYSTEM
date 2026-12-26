<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Fold, Expand, SwitchButton, OfficeBuilding, Compass, Close, FullScreen } from '@element-plus/icons-vue'
import { useAuthStore } from '@/stores/auth'
import { useTabsStore } from '@/stores/tabs'
import SidebarMenu from './SidebarMenu.vue'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const tabsStore = useTabsStore()
const collapsed = ref(false)

const activeMenu = computed(() => route.path)
const tenantLabel = computed(() => {
  if (auth.user?.is_platform) return '平台运营中心'
  return auth.tenant?.name || '企业租户'
})
const userInitial = computed(() => {
  const name = auth.user?.nickname || auth.user?.username || 'A'
  return name.slice(0, 1).toUpperCase()
})

watch(
  () => route.path,
  (path) => {
    if (path && path !== '/login' && route.name !== 'NotFound') {
      tabsStore.addTab(path, String(route.meta.title || '页面'))
    }
  },
  { immediate: true },
)

function goTab(path: string) {
  if (route.path !== path) {
    router.push(path)
  }
}

function closeTab(path: string) {
  const nextPath = tabsStore.removeTab(path)
  if (route.path === path && nextPath) {
    router.push(nextPath)
  }
}

function toggleFullscreen() {
  if (!document.fullscreenElement) {
    document.documentElement.requestFullscreen?.()
  } else {
    document.exitFullscreen?.()
  }
}

function handleLogout() {
  tabsStore.reset()
  auth.logout()
  router.replace('/login')
}
</script>

<template>
  <el-container class="layout-shell">
    <!-- Classic Enterprise Dark Sidebar -->
    <el-aside :width="collapsed ? '64px' : '220px'" class="layout-aside">
      <div class="brand" :class="{ 'is-collapsed': collapsed }">
        <div class="brand-logo">
          <el-icon :size="18"><Compass /></el-icon>
        </div>
        <div v-if="!collapsed" class="brand-text">
          <span class="brand-name">寻迹 SaaS</span>
          <span class="brand-sub">Spatial Console</span>
        </div>
      </div>

      <el-scrollbar class="menu-scroll">
        <el-menu
          :default-active="activeMenu"
          :collapse="collapsed"
          :collapse-transition="false"
          router
          background-color="#0f172a"
          text-color="#cbd5e1"
          active-text-color="#ffffff"
          class="side-menu"
        >
          <SidebarMenu :menus="auth.menus" />
        </el-menu>
      </el-scrollbar>

      <div v-if="!collapsed" class="aside-footer">
        <div class="tenant-box">
          <el-icon color="#2dd4bf"><OfficeBuilding /></el-icon>
          <span class="tenant-name">{{ tenantLabel }}</span>
        </div>
      </div>
    </el-aside>

    <!-- Full-Width Light Workspace -->
    <el-container class="main-container">
      <el-header class="layout-header">
        <div class="header-left">
          <el-button text class="icon-btn" @click="collapsed = !collapsed">
            <el-icon :size="18"><Expand v-if="collapsed" /><Fold v-else /></el-icon>
          </el-button>
          <el-breadcrumb separator="/">
            <el-breadcrumb-item>{{ tenantLabel }}</el-breadcrumb-item>
            <el-breadcrumb-item>{{ route.meta.title || '控制台' }}</el-breadcrumb-item>
          </el-breadcrumb>
        </div>

        <div class="header-right">
          <el-tooltip content="全屏" placement="bottom">
            <el-button text class="icon-btn" @click="toggleFullscreen">
              <el-icon :size="16"><FullScreen /></el-icon>
            </el-button>
          </el-tooltip>

          <div class="header-divider" />

          <div class="user-info">
            <div class="user-avatar">{{ userInitial }}</div>
            <span class="user-name">{{ auth.user?.nickname || auth.user?.username }}</span>
            <el-tag size="small" :type="auth.user?.is_platform ? 'danger' : 'success'" effect="light">
              {{ auth.user?.is_platform ? '平台超管' : '租户管理员' }}
            </el-tag>
          </div>

          <el-button link type="danger" :icon="SwitchButton" @click="handleLogout">退出</el-button>
        </div>
      </el-header>

      <!-- Multi-Tab Navigation Bar -->
      <div class="tabs-bar">
        <div
          v-for="tab in tabsStore.tabs"
          :key="tab.path"
          class="tab-item"
          :class="{ 'is-active': route.path === tab.path }"
          @click="goTab(tab.path)"
        >
          <span class="tab-dot" />
          <span>{{ tab.title }}</span>
          <el-icon v-if="tab.closable" class="tab-close" @click.stop="closeTab(tab.path)"><Close /></el-icon>
        </div>
      </div>

      <!-- 100% Full-Width Fluid Workspace -->
      <el-main class="layout-main">
        <router-view />
      </el-main>
    </el-container>
  </el-container>
</template>

<style scoped>
.layout-shell {
  height: 100vh;
  width: 100vw;
  overflow: hidden;
  background: var(--app-bg);
}

.layout-aside {
  background: #0f172a;
  color: #fff;
  display: flex;
  flex-direction: column;
  transition: width 0.2s ease;
  box-shadow: 2px 0 8px rgba(15, 23, 42, 0.14);
  z-index: 20;
}

.brand {
  height: 52px;
  padding: 0 16px;
  display: flex;
  align-items: center;
  gap: 10px;
  background: #0b1222;
  border-bottom: 1px solid rgba(255, 255, 255, 0.06);
  flex-shrink: 0;
}

.brand.is-collapsed {
  justify-content: center;
  padding: 0;
}

.brand-logo {
  width: 30px;
  height: 30px;
  border-radius: 7px;
  background: linear-gradient(135deg, #14b8a6 0%, #0f7f75 100%);
  display: flex;
  align-items: center;
  justify-content: center;
  color: #fff;
  flex-shrink: 0;
}

.brand-text {
  display: flex;
  flex-direction: column;
  line-height: 1.1;
}

.brand-name {
  font-size: 14.5px;
  font-weight: 700;
  color: #f8fafc;
}

.brand-sub {
  font-size: 10.5px;
  color: #64748b;
  margin-top: 2px;
}

.menu-scroll {
  flex: 1;
}

.side-menu {
  border-right: none;
  padding: 8px 0;
}

.side-menu :deep(.el-menu-item),
.side-menu :deep(.el-sub-menu__title) {
  height: 44px;
  line-height: 44px;
  font-size: 13.5px;
}

.side-menu :deep(.el-sub-menu .el-menu-item) {
  background-color: #0b1222 !important;
  height: 40px;
  line-height: 40px;
}

.side-menu :deep(.el-menu-item.is-active) {
  background-color: #0f7f75 !important;
  color: #ffffff !important;
  font-weight: 500;
}

.side-menu :deep(.el-menu-item:hover),
.side-menu :deep(.el-sub-menu__title:hover) {
  background-color: rgba(255, 255, 255, 0.08) !important;
}

.aside-footer {
  padding: 10px 12px;
  border-top: 1px solid rgba(255, 255, 255, 0.06);
  background: #0b1222;
}

.tenant-box {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 7px 10px;
  border-radius: 6px;
  background: rgba(255, 255, 255, 0.05);
  color: #e2e8f0;
  font-size: 12px;
}

.tenant-name {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.main-container {
  min-width: 0;
  display: flex;
  flex-direction: column;
  height: 100vh;
}

.layout-header {
  height: 52px;
  background: #ffffff;
  border-bottom: 1px solid var(--app-border);
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 18px;
  flex-shrink: 0;
}

.header-left,
.header-right {
  display: flex;
  align-items: center;
  gap: 12px;
}

.icon-btn {
  padding: 6px;
  color: #475569;
}

.header-divider {
  width: 1px;
  height: 18px;
  background: #e5e7eb;
}

.user-info {
  display: flex;
  align-items: center;
  gap: 8px;
}

.user-avatar {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  background: #0f7f75;
  color: #fff;
  font-weight: 700;
  font-size: 12px;
  display: flex;
  align-items: center;
  justify-content: center;
}

.user-name {
  font-size: 13px;
  font-weight: 500;
  color: #111827;
}

.tabs-bar {
  height: 38px;
  background: #ffffff;
  border-bottom: 1px solid var(--app-border);
  padding: 0 16px;
  display: flex;
  align-items: center;
  gap: 6px;
  overflow-x: auto;
  flex-shrink: 0;
}

.tab-item {
  height: 26px;
  padding: 0 10px;
  border-radius: 4px;
  border: 1px solid #e5e7eb;
  background: #f9fafb;
  color: #4b5563;
  font-size: 12px;
  display: inline-flex;
  align-items: center;
  gap: 6px;
  cursor: pointer;
  white-space: nowrap;
  user-select: none;
  transition: all 0.15s ease;
}

.tab-item:hover {
  border-color: #0f7f75;
  color: #0f7f75;
}

.tab-item.is-active {
  background: #0f7f75;
  border-color: #0f7f75;
  color: #ffffff;
}

.tab-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #cbd5e1;
}

.tab-item.is-active .tab-dot {
  background: #ffffff;
}

.tab-close {
  font-size: 12px;
  border-radius: 50%;
  padding: 1px;
}

.tab-close:hover {
  background: rgba(0, 0, 0, 0.15);
}

.layout-main {
  flex: 1;
  padding: 14px 16px;
  overflow-y: auto;
  overflow-x: hidden;
  width: 100%;
  box-sizing: border-box;
}
</style>
