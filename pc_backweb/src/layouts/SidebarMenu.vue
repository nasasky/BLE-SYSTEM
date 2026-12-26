<script setup lang="ts">
import type { SysMenu } from '@/types/api'

defineProps<{ menus: SysMenu[] }>()
</script>

<template>
  <template v-for="item in menus" :key="item.id">
    <el-sub-menu v-if="item.children && item.children.length > 0" :index="item.path || String(item.id)">
      <template #title>
        <el-icon v-if="item.icon"><component :is="item.icon" /></el-icon>
        <span>{{ item.title }}</span>
      </template>
      <SidebarMenu :menus="item.children" />
    </el-sub-menu>
    <el-menu-item v-else :index="item.path">
      <el-icon v-if="item.icon"><component :is="item.icon" /></el-icon>
      <template #title>{{ item.title }}</template>
    </el-menu-item>
  </template>
</template>
