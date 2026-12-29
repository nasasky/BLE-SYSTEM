<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus, Refresh, Search } from '@element-plus/icons-vue'
import { beaconApi, venueApi } from '@/api/admin'
import type { Beacon, BeaconReportLog, Venue } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const activeTab = ref('list')
const loading = ref(false)
const list = ref<Beacon[]>([])
const reports = ref<BeaconReportLog[]>([])
const reportDeviceFilter = ref('')
const venues = ref<Venue[]>([])
const keyword = ref('')
const dialogVisible = ref(false)
const editingId = ref<number | null>(null)
const form = reactive({
  venue_id: 0,
  floor_id: 0,
  device_id: '',
  name: '',
  advertised_name: '',
  latitude: 31.23041,
  longitude: 121.47371,
  tx_power: -59,
  status: 1,
})

const venueMap = computed(() => {
  const m = new Map<number, string>()
  for (const v of venues.value) m.set(v.id, v.name)
  return m
})

function isOnline(row: Beacon): boolean {
  if (!row.last_seen_at) return false
  return Date.now() - new Date(row.last_seen_at).getTime() <= 10 * 60 * 1000
}

function haversineMeters(lat1: number, lng1: number, lat2: number, lng2: number): number {
  const R = 6371000
  const toRad = (deg: number) => (deg * Math.PI) / 180
  const dLat = toRad(lat2 - lat1)
  const dLng = toRad(lng2 - lng1)
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2
  return 2 * R * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))
}

function driftMeters(row: Beacon): number | null {
  if (!row.last_seen_lat || !row.last_seen_lng || !row.latitude || !row.longitude) return null
  if ((row.last_seen_acc || 0) > 50) return null
  const d = haversineMeters(row.latitude, row.longitude, row.last_seen_lat, row.last_seen_lng)
  return d > 100 ? Math.round(d) : null
}

const filteredList = computed(() => {
  const kw = keyword.value.trim().toLowerCase()
  if (!kw) return list.value
  return list.value.filter(
    (b) =>
      b.name.toLowerCase().includes(kw) ||
      b.advertised_name.toLowerCase().includes(kw) ||
      b.device_id.toLowerCase().includes(kw),
  )
})
const beaconPager = usePagination(filteredList)
const reportPager = usePagination(reports)

async function loadData() {
  loading.value = true
  try {
    const [bRes, vRes, rRes] = await Promise.all([
      beaconApi.list(),
      venueApi.list(),
      beaconApi.reports({ device_id: reportDeviceFilter.value.trim() || undefined }),
    ])
    list.value = bRes || []
    venues.value = vRes || []
    reports.value = rRes || []
  } finally {
    loading.value = false
  }
}

function reasonTag(reason: string) {
  if (reason === 'first_seen') return { text: '首次出现', type: 'success' as const }
  if (reason === 'signal_change') return { text: '信号变化', type: 'warning' as const }
  return { text: '心跳保活', type: 'info' as const }
}

function openCreate() {
  editingId.value = null
  Object.assign(form, {
    venue_id: venues.value[0]?.id || 0,
    floor_id: 0,
    device_id: '',
    name: '',
    advertised_name: '',
    latitude: 31.23041,
    longitude: 121.47371,
    tx_power: -59,
    status: 1,
  })
  dialogVisible.value = true
}

function openEdit(row: Beacon) {
  editingId.value = row.id
  Object.assign(form, row)
  dialogVisible.value = true
}

async function save() {
  if (editingId.value) {
    await beaconApi.update(editingId.value, form)
  } else {
    await beaconApi.create(form)
  }
  ElMessage.success('保存成功（已同步刷新 Redis 信标缓存）')
  dialogVisible.value = false
  await loadData()
}

async function remove(row: Beacon) {
  await ElMessageBox.confirm(`确认删除信标「${row.name}」？`, '提示', { type: 'warning' })
  await beaconApi.remove(row.id)
  ElMessage.success('已删除')
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">BLE 信标台账管理</h2>
        <p class="page-banner-sub">登记室内蓝牙信标坐标与参考 TxPower，变更后自动更新云端下发缓存</p>
      </div>
      <el-button v-perm="'beacon:create'" type="primary" :icon="Plus" @click="openCreate">新增信标</el-button>
    </div>

    <div class="surface-card">
      <div class="surface-card-header">
        <div style="display: flex; align-items: center; gap: 16px; flex-wrap: wrap">
          <el-tabs v-model="activeTab" style="margin-bottom: -14px">
            <el-tab-pane :label="`信标台账 (${filteredList.length})`" name="list" />
            <el-tab-pane :label="`上报记录 (${reports.length})`" name="reports" />
          </el-tabs>
        </div>
        <div style="display: flex; align-items: center; gap: 10px">
          <el-input
            v-if="activeTab === 'list'"
            v-model="keyword"
            :prefix-icon="Search"
            placeholder="搜索信标名称、广播名或设备ID"
            clearable
            style="width: 240px"
          />
          <el-input
            v-else
            v-model="reportDeviceFilter"
            :prefix-icon="Search"
            placeholder="按设备 ID 筛选"
            clearable
            style="width: 210px"
            @keyup.enter="loadData"
          />
          <el-button :icon="Refresh" :loading="loading" @click="loadData">刷新</el-button>
        </div>
      </div>

      <el-table v-if="activeTab === 'list'" :data="beaconPager.pagedData.value" v-loading="loading" empty-text="暂无信标配置">
        <el-table-column prop="name" label="信标名称" min-width="150">
          <template #default="{ row }"><strong>{{ row.name }}</strong></template>
        </el-table-column>
        <el-table-column label="所属场地" min-width="140">
          <template #default="{ row }">
            <el-tag effect="plain" size="small">{{ venueMap.get(row.venue_id) || `场地 #${row.venue_id}` }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="advertised_name" label="广播名称" min-width="140">
          <template #default="{ row }"><span class="mono-code">{{ row.advertised_name || '-' }}</span></template>
        </el-table-column>
        <el-table-column prop="device_id" label="设备平台 ID" min-width="160">
          <template #default="{ row }"><span class="mono-code">{{ row.device_id }}</span></template>
        </el-table-column>
        <el-table-column label="在线/状态" width="130">
          <template #default="{ row }">
            <div style="display: flex; flex-direction: column; gap: 4px; align-items: flex-start">
              <el-tag :type="isOnline(row) ? 'success' : 'info'" size="small">
                {{ isOnline(row) ? '在线' : '离线' }}
              </el-tag>
              <el-tag v-if="driftMeters(row) !== null" type="danger" size="small" effect="light">
                疑似移位 {{ driftMeters(row) }}m
              </el-tag>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="登记基准坐标" width="200">
          <template #default="{ row }">
            <span class="mono-code tabular-nums">{{ row.latitude.toFixed(6) }}, {{ row.longitude.toFixed(6) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="最近观测 (RSSI / 遥测 / IP)" min-width="230">
          <template #default="{ row }">
            <div v-if="row.last_seen_at" style="font-size: 12px; line-height: 1.5">
              <div>
                <span class="mono-code tabular-nums">{{ row.last_rssi }} dBm</span>
                <span v-if="row.battery_mv" style="margin-left: 6px; color: #059669">
                  {{ (row.battery_mv / 1000).toFixed(2) }}V
                </span>
                <span v-if="row.temperature_c != null" style="margin-left: 6px; color: #d97706">
                  {{ row.temperature_c.toFixed(1) }}°C
                </span>
              </div>
              <div style="color: #6b7280">
                <span v-if="row.last_seen_ip">IP: {{ row.last_seen_ip }}</span>
                <span v-if="row.last_seen_lat && row.last_seen_lng" style="margin-left: 6px">
                  · 手机 {{ row.last_seen_lat.toFixed(4) }},{{ row.last_seen_lng.toFixed(4) }}
                </span>
              </div>
            </div>
            <span v-else style="color: #9ca3af; font-size: 12px">尚未观测上报</span>
          </template>
        </el-table-column>
        <el-table-column label="参考 RSSI" width="105">
          <template #default="{ row }">
            <el-tag type="info" size="small" class="tabular-nums">{{ row.tx_power }} dBm</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-button v-perm="'beacon:edit'" link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button v-perm="'beacon:delete'" link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <el-table v-else :data="reportPager.pagedData.value" v-loading="loading" empty-text="暂无信标上报记录">
        <el-table-column label="信标" min-width="150">
          <template #default="{ row }">
            <strong>{{ row.beacon_name }}</strong>
            <div style="font-size: 11.5px; color: #7b96a8">{{ row.device_id }}</div>
          </template>
        </el-table-column>
        <el-table-column label="上报人" width="130">
          <template #default="{ row }">{{ row.nickname || row.username || `#${row.user_id}` }}</template>
        </el-table-column>
        <el-table-column label="触发原因" width="100">
          <template #default="{ row }">
            <el-tag :type="reasonTag(row.reason).type" size="small">{{ reasonTag(row.reason).text }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="信号 / 估算距离" width="160">
          <template #default="{ row }">
            <span class="mono-code tabular-nums">{{ row.rssi }} dBm</span>
            <span style="margin-left: 6px; color: #2dd4bf; font-weight: 600">≈ {{ row.distance_m.toFixed(1) }} m</span>
          </template>
        </el-table-column>
        <el-table-column label="电量 / 温度" width="120">
          <template #default="{ row }">
            <span v-if="row.battery_mv">{{ (row.battery_mv / 1000).toFixed(2) }}V</span>
            <span v-if="row.temperature_c != null" style="margin-left: 4px">{{ row.temperature_c.toFixed(1) }}°C</span>
            <span v-if="!row.battery_mv && row.temperature_c == null">-</span>
          </template>
        </el-table-column>
        <el-table-column label="手机位置 / 出口 IP" min-width="210">
          <template #default="{ row }">
            <div style="font-size: 12px">
              <span v-if="row.latitude && row.longitude" class="tabular-nums">
                {{ row.latitude.toFixed(5) }}, {{ row.longitude.toFixed(5) }}
              </span>
              <span v-else>-</span>
              <div style="color: #7b96a8">IP: {{ row.client_ip || '-' }}</div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="reported_at" label="上报时间" min-width="180">
          <template #default="{ row }"><span class="tabular-nums">{{ row.reported_at }}</span></template>
        </el-table-column>
      </el-table>
      <TablePagination
        v-if="activeTab === 'list'"
        v-model:page="beaconPager.page.value"
        v-model:page-size="beaconPager.pageSize.value"
        :total="beaconPager.total.value"
      />
      <TablePagination
        v-else
        v-model:page="reportPager.page.value"
        v-model:page-size="reportPager.pageSize.value"
        :total="reportPager.total.value"
      />
    </div>

    <el-dialog v-model="dialogVisible" :title="editingId ? '编辑信标' : '新增信标'" width="540px">
      <el-form :model="form" label-position="top">
        <el-row :gutter="14">
          <el-col :span="12">
            <el-form-item label="所属场地">
              <el-select v-model="form.venue_id" style="width: 100%" placeholder="选择场地">
                <el-option v-for="v in venues" :key="v.id" :label="v.name" :value="v.id" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="信标名称"><el-input v-model="form.name" placeholder="大厅东侧信标" /></el-form-item>
          </el-col>
        </el-row>
        <el-row :gutter="14">
          <el-col :span="12">
            <el-form-item label="广播名称 (advertisedName)"><el-input v-model="form.advertised_name" placeholder="Beacon-East-01" /></el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="设备平台 ID"><el-input v-model="form.device_id" placeholder="MAC 或 UUID" /></el-form-item>
          </el-col>
        </el-row>
        <el-row :gutter="14">
          <el-col :span="8">
            <el-form-item label="纬度"><el-input-number v-model="form.latitude" :precision="6" :step="0.0001" style="width: 100%" /></el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="经度"><el-input-number v-model="form.longitude" :precision="6" :step="0.0001" style="width: 100%" /></el-form-item>
          </el-col>
          <el-col :span="8">
            <el-form-item label="1m 参考 TxPower"><el-input-number v-model="form.tx_power" style="width: 100%" /></el-form-item>
          </el-col>
        </el-row>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>
