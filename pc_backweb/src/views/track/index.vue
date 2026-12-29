<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { Search } from '@element-plus/icons-vue'
import { monitorApi } from '@/api/admin'
import type { PositionTrack } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const loading = ref(false)
const list = ref<PositionTrack[]>([])
const userIdFilter = ref<string>('')
const { page, pageSize, total, pagedData } = usePagination(list)

async function loadData() {
  loading.value = true
  try {
    const uid = userIdFilter.value ? Number(userIdFilter.value) : undefined
    list.value = (await monitorApi.tracks({ user_id: uid })) || []
  } finally {
    loading.value = false
  }
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">历史轨迹回放</h2>
        <p class="page-banner-sub">基于 MongoDB 时序地理集合查询租户下终端的历史定位轨迹</p>
      </div>
    </div>

    <div class="surface-card">
      <div class="surface-card-header">
        <div style="display: flex; gap: 10px; align-items: center">
          <el-input v-model="userIdFilter" placeholder="按用户 ID 筛选" style="width: 180px" clearable />
          <el-button type="primary" :icon="Search" :loading="loading" @click="loadData">查询轨迹</el-button>
        </div>
        <el-tag type="info" effect="plain">最新 {{ list.length }} 条记录</el-tag>
      </div>

      <el-table :data="pagedData" v-loading="loading" empty-text="暂无轨迹数据">
        <el-table-column prop="user_id" label="用户 ID" width="100">
          <template #default="{ row }"><span class="mono-code">#{{ row.user_id }}</span></template>
        </el-table-column>
        <el-table-column prop="source" label="定位源" width="100">
          <template #default="{ row }">
            <el-tag :type="row.source === 'ble' ? 'warning' : 'primary'" size="small">{{ row.source.toUpperCase() }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="经纬度" min-width="210">
          <template #default="{ row }">
            <span class="mono-code tabular-nums">{{ row.latitude.toFixed(6) }}, {{ row.longitude.toFixed(6) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="精度" width="100">
          <template #default="{ row }"><span class="tabular-nums">{{ row.accuracy_meters.toFixed(1) }} m</span></template>
        </el-table-column>
        <el-table-column label="可信度" width="140">
          <template #default="{ row }">
            <el-progress :percentage="Math.round((row.confidence || 0) * 100)" :stroke-width="6" />
          </template>
        </el-table-column>
        <el-table-column prop="beacon_count" label="信标数" width="90" />
        <el-table-column prop="recorded_at" label="采集时间" min-width="200">
          <template #default="{ row }"><span class="tabular-nums">{{ row.recorded_at }}</span></template>
        </el-table-column>
      </el-table>
      <TablePagination v-model:page="page" v-model:page-size="pageSize" :total="total" />
    </div>
  </div>
</template>
