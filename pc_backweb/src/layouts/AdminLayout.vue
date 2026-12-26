<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Fold, Expand, SwitchButton, Compass, Close, FullScreen } from '@element-plus/icons-vue'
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
  if (route.path !== path) router.push(path)
}

function closeTab(path: string) {
  const nextPath = tabsStore.removeTab(path)
  if (route.path === path && nextPath) router.push(nextPath)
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
  <el-container class="tech-layout">
    <el-aside :width="collapsed ? '64px' : '220px'" class="tech-sider">
      <div class="tech-logo" :class="{ 'is-collapsed': collapsed }">
        <el-icon :size="20" color="#2dd4bf"><Compass /></el-icon>
        <span v-if="!collapsed" class="tech-logo-title">寻迹管理平台</span>
      </div>

      <el-scrollbar class="tech-menu-scroll">
        <el-menu
          :default-active="activeMenu"
          :collapse="collapsed"
          :collapse-transition="false"
          router
          background-color="#08131f"
          text-color="#8ea8b8"
          active-text-color="#2dd4bf"
          class="tech-menu"
        >
          <SidebarMenu :menus="auth.menus" />
        </el-menu>
      </el-scrollbar>
    </el-aside>

    <el-container class="tech-main-wrap">
      <el-header class="tech-header">
        <div class="header-left">
          <el-button text class="header-icon-btn" @click="collapsed = !collapsed">
            <el-icon :size="17"><Expand v-if="collapsed" /><Fold v-else /></el-icon>
          </el-button>
          <el-breadcrumb separator="/">
            <el-breadcrumb-item>{{ tenantLabel }}</el-breadcrumb-item>
            <el-breadcrumb-item>{{ route.meta.title || '控制台' }}</el-breadcrumb-item>
          </el-breadcrumb>
        </div>

        <div class="header-right">
          <el-tooltip content="全屏" placement="bottom">
            <el-button text class="header-icon-btn" @click="toggleFullscreen">
              <el-icon :size="16"><FullScreen /></el-icon>
            </el-button>
          </el-tooltip>

          <div class="header-user">
            <div class="header-avatar">{{ userInitial }}</div>
            <span class="header-username">{{ auth.user?.nickname || auth.user?.username }}</span>
            <el-tag size="small" :type="auth.user?.is_platform ? 'danger' : 'success'" effect="dark">
              {{ auth.user?.is_platform ? '平台管理员' : '租户管理员' }}
            </el-tag>
          </div>

          <el-button text type="danger" :icon="SwitchButton" @click="handleLogout">退出</el-button>
        </div>
      </el-header>

      <div class="tech-tabs">
        <div
          v-for="tab in tabsStore.tabs"
          :key="tab.path"
          class="tech-tab"
          :class="{ 'is-active': route.path === tab.path }"
          @click="goTab(tab.path)"
        >
          <span>{{ tab.title }}</span>
          <el-icon v-if="tab.closable" class="tech-tab-close" @click.stop="closeTab(tab.path)"><Close /></el-icon>
        </div>
      </div>

      <el-main class="tech-content">
        <router-view />
      </el-main>
    </el-container>
  </el-container>
</template>

<style scoped>
.tech-layout {
  height: 100vh;
  width: 100vw;
  overflow: hidden;
  background: var(--tech-bg);
}

.tech-sider {
  background: #08131f;
  border-right: 1px solid #162e42;
  display: flex;
  flex-direction: column;
  transition: width 0.2s ease;
  z-index: 20;
}

.tech-logo {
  height: 52px;
  padding: 0 18px;
  display: flex;
  align-items: center;
  gap: 10px;
  border-bottom: 1px solid #162e42;
  flex-shrink: 0;
}

.tech-logo.is-collapsed {
  justify-content: center;
  padding: 0;
}

.tech-logo-title {
  color: #e6f7f5;
  font-size: 15px;
  font-weight: 600;
  white-space: nowrap;
  letter-spacing: 0.4px;
}

.tech-menu-scroll {
  flex: 1;
}

.tech-menu {
  border-right: none;
  padding: 8px 0;
}

.tech-menu :deep(.el-menu-item),
.tech-menu :deep(.el-sub-menu__title) {
  height: 40px;
  line-height: 40px;
  margin: 4px 8px;
  border-radius: 6px;
  font-size: 13.5px;
}

.tech-menu :deep(.el-sub-menu .el-menu) {
  background-color: #060e17;
  padding: 2px 0;
}

.tech-menu :deep(.el-menu-item.is-active) {
  background: rgba(20, 184, 166, 0.14) !important;
  color: #2dd4bf !important;
  border-left: 2px solid #2dd4bf;
}

.tech-menu :deep(.el-menu-item:hover),
.tech-menu :deep(.el-sub-menu__title:hover) {
  color: #e6f7f5 !important;
  background-color: rgba(255, 255, 255, 0.05) !important;
}

.tech-main-wrap {
  min-width: 0;
  display: flex;
  flex-direction: column;
  height: 100vh;
}

.tech-header {
  height: 52px;
  background: #0b1926;
  border-bottom: 1px solid #162e42;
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

.header-icon-btn {
  padding: 6px;
  color: #93b0c2;
}

.header-user {
  display: flex;
  align-items: center;
  gap: 8px;
}

.header-avatar {
  width: 28px;
  height: 28px;
  border-radius: 50%;
  background: rgba(20, 184, 166, 0.2);
  border: 1px solid #2dd4bf;
  color: #2dd4bf;
  font-size: 12px;
  font-weight: 700;
  display: flex;
  align-items: center;
  justify-content: center;
}

.header-username {
  font-size: 13px;
  color: #dcebf2;
}

.tech-tabs {
  height: 36px;
  background: #091622;
  border-bottom: 1px solid #162e42;
  padding: 0 16px;
  display: flex;
  align-items: center;
  gap: 6px;
  overflow-x: auto;
  flex-shrink: 0;
}

.tech-tab {
  height: 25px;
  padding: 0 10px;
  border-radius: 4px;
  border: 1px solid #183044;
  background: #0c1926;
  color: #7b96a8;
  font-size: 12px;
  display: inline-flex;
  align-items: center;
  gap: 6px;
  cursor: pointer;
  white-space: nowrap;
}

.tech-tab.is-active {
  background: rgba(20, 184, 166, 0.16);
  border-color: #2dd4bf;
  color: #2dd4bf;
}

.tech-tab-close {
  font-size: 12px;
}

.tech-content {
  flex: 1;
  padding: 14px 16px;
  overflow-y: auto;
  overflow-x: hidden;
  width: 100%;
  box-sizing: border-box;
}
</style>
