<script setup lang="ts">
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import * as echarts from 'echarts'
import {
  Refresh,
  OfficeBuilding,
  Connection,
  MapLocation,
  User,
  UserFilled,
  ArrowRight,
} from '@element-plus/icons-vue'
import { beaconApi, monitorApi, venueApi } from '@/api/admin'
import type { Beacon, Venue } from '@/types/api'

const router = useRouter()
const loading = ref(false)
const onlineList = ref<Record<string, string>[]>([])
const venues = ref<Venue[]>([])
const beacons = ref<Beacon[]>([])

const spatialChartRef = ref<HTMLElement>()
const donutChartRef = ref<HTMLElement>()
let spatialChart: echarts.ECharts | null = null
let donutChart: echarts.ECharts | null = null

const gpsCount = computed(() => onlineList.value.filter((i) => i.source === 'gps').length)
const bleCount = computed(() => onlineList.value.filter((i) => i.source === 'ble').length)

const quickLinks = [
  { title: '场地管理', desc: '维护定位基准坐标', path: '/location/venue', icon: OfficeBuilding, color: '#0f7f75' },
  { title: '信标台账', desc: '登记 BLE 信标参数', path: '/location/beacon', icon: Connection, color: '#2563eb' },
  { title: '轨迹回放', desc: '查询 MongoDB 轨迹', path: '/location/track', icon: MapLocation, color: '#7c3aed' },
  { title: '账号管理', desc: '成员与角色分配', path: '/system/user', icon: User, color: '#d97706' },
  { title: '角色权限', desc: '树形菜单授权', path: '/system/role', icon: UserFilled, color: '#059669' },
]

function renderCharts() {
  if (spatialChartRef.value) {
    if (!spatialChart) spatialChart = echarts.init(spatialChartRef.value)
    const beaconPoints = beacons.value.map((b) => [b.longitude, b.latitude, b.name])
    const onlinePoints = onlineList.value
      .map((p) => [Number(p.longitude), Number(p.latitude), `终端 #${p.user_id} (${p.source?.toUpperCase()})`])
      .filter(([lng, lat]) => Number.isFinite(lng) && Number.isFinite(lat))

    spatialChart.setOption({
      tooltip: {
        trigger: 'item',
        formatter: (params: { seriesName: string; data: [number, number, string] }) =>
          `${params.seriesName}<br/><b>${params.data[2]}</b><br/>Lng: ${params.data[0].toFixed(5)}<br/>Lat: ${params.data[1].toFixed(5)}`,
      },
      legend: {
        data: ['BLE 信标', '在线终端'],
        top: 0,
        right: 8,
        textStyle: { color: '#93b0c2', fontSize: 12 },
      },
      grid: { left: 56, right: 24, top: 34, bottom: 32 },
      xAxis: {
        name: '经度',
        nameTextStyle: { color: '#7b96a8' },
        type: 'value',
        scale: true,
        axisLine: { lineStyle: { color: '#1c3549' } },
        splitLine: { lineStyle: { color: '#142838', type: 'dashed' } },
        axisLabel: { color: '#7b96a8', fontSize: 11 },
      },
      yAxis: {
        name: '纬度',
        nameTextStyle: { color: '#7b96a8' },
        type: 'value',
        scale: true,
        axisLine: { lineStyle: { color: '#1c3549' } },
        splitLine: { lineStyle: { color: '#142838', type: 'dashed' } },
        axisLabel: { color: '#7b96a8', fontSize: 11 },
      },
      series: [
        {
          name: 'BLE 信标',
          type: 'scatter',
          symbolSize: 13,
          itemStyle: { color: '#2dd4bf', opacity: 0.9 },
          data: beaconPoints,
        },
        {
          name: '在线终端',
          type: 'effectScatter',
          symbolSize: 15,
          rippleEffect: { brushType: 'stroke', scale: 2.6 },
          itemStyle: { color: '#38bdf8' },
          data: onlinePoints,
        },
      ],
    })
  }

  if (donutChartRef.value) {
    if (!donutChart) donutChart = echarts.init(donutChartRef.value)
    const hasOnline = gpsCount.value + bleCount.value > 0
    donutChart.setOption({
      tooltip: { trigger: 'item' },
      legend: {
        bottom: 4,
        textStyle: { color: '#93b0c2', fontSize: 12 },
      },
      series: [
        {
          name: '来源占比',
          type: 'pie',
          radius: ['52%', '74%'],
          center: ['50%', '44%'],
          avoidLabelOverlap: false,
          label: { show: false },
          itemStyle: { borderRadius: 6, borderColor: '#0c1926', borderWidth: 2 },
          data: hasOnline
            ? [
                { value: gpsCount.value, name: 'GPS 定位', itemStyle: { color: '#38bdf8' } },
                { value: bleCount.value, name: 'BLE 室内', itemStyle: { color: '#2dd4bf' } },
              ]
            : [
                { value: beacons.value.length || 1, name: '待上线终端', itemStyle: { color: '#1c3549' } },
                { value: venues.value.length || 1, name: '已接入场地', itemStyle: { color: '#2dd4bf' } },
              ],
        },
      ],
    })
  }
}

function handleResize() {
  spatialChart?.resize()
  donutChart?.resize()
}

async function loadData() {
  loading.value = true
  try {
    const [onlineRes, venueRes, beaconRes] = await Promise.allSettled([
      monitorApi.online(),
      venueApi.list(),
      beaconApi.list(),
    ])
    onlineList.value = onlineRes.status === 'fulfilled' && onlineRes.value ? onlineRes.value : []
    venues.value = venueRes.status === 'fulfilled' && venueRes.value ? venueRes.value : []
    beacons.value = beaconRes.status === 'fulfilled' && beaconRes.value ? beaconRes.value : []
    await nextTick()
    renderCharts()
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  loadData()
  window.addEventListener('resize', handleResize)
})

onBeforeUnmount(() => {
  window.removeEventListener('resize', handleResize)
  spatialChart?.dispose()
  donutChart?.dispose()
})
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">实时监控</h2>
      </div>
      <el-button type="primary" :icon="Refresh" :loading="loading" @click="loadData">刷新数据</el-button>
    </div>

    <!-- Flat KPI Strip -->
    <div class="kpi-strip">
      <div class="kpi-cell">
        <div class="kpi-label">在线终端</div>
        <div class="kpi-value tabular-nums">{{ onlineList.length }}</div>
      </div>
      <div class="kpi-cell">
        <div class="kpi-label">接入场地</div>
        <div class="kpi-value tabular-nums">{{ venues.length }}</div>
      </div>
      <div class="kpi-cell">
        <div class="kpi-label">BLE 信标</div>
        <div class="kpi-value tabular-nums">{{ beacons.length }}</div>
      </div>
      <div class="kpi-cell">
        <div class="kpi-label">GPS / BLE 在线</div>
        <div class="kpi-value tabular-nums">{{ gpsCount }} / {{ bleCount }}</div>
      </div>
    </div>

    <!-- Visualization Row -->
    <div class="viz-grid">
      <div class="surface-card">
        <div class="surface-card-header">
          <span class="surface-card-title">空间点位分布（信标 + 在线终端）</span>
          <el-tag size="small" type="info" effect="plain">
            {{ beacons.length + onlineList.length }} 个坐标点
          </el-tag>
        </div>
        <div class="chart-wrap">
          <div ref="spatialChartRef" class="chart-canvas" />
          <div v-if="!beacons.length && !onlineList.length" class="chart-empty">
            暂无坐标数据，前往「信标管理」登记信标或由 App 上报位置后自动绘制
          </div>
        </div>
      </div>

      <div class="surface-card">
        <div class="surface-card-header">
          <span class="surface-card-title">定位来源与资源构成</span>
          <el-tag size="small" type="success" effect="light">运行正常</el-tag>
        </div>
        <div class="chart-wrap">
          <div ref="donutChartRef" class="chart-canvas" />
        </div>
      </div>
    </div>

    <!-- Bottom Operational Row -->
    <div class="bottom-grid">
      <div class="surface-card">
        <div class="surface-card-header">
          <span class="surface-card-title">在线终端列表</span>
          <el-tag size="small" type="info" effect="plain">共 {{ onlineList.length }} 台</el-tag>
        </div>

        <el-table :data="onlineList" v-loading="loading" empty-text="暂无在线上报的终端">
          <el-table-column prop="user_id" label="用户 ID" width="110">
            <template #default="{ row }"><span class="mono-code">#{{ row.user_id }}</span></template>
          </el-table-column>
          <el-table-column prop="source" label="定位来源" width="110">
            <template #default="{ row }">
              <el-tag :type="row.source === 'ble' ? 'warning' : 'success'" size="small">
                {{ row.source?.toUpperCase() || 'UNKNOWN' }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column label="经纬度坐标" min-width="200">
            <template #default="{ row }">
              <span class="tabular-nums mono-code">{{ row.latitude }}, {{ row.longitude }}</span>
            </template>
          </el-table-column>
          <el-table-column prop="accuracy" label="精度" width="100">
            <template #default="{ row }"><span class="tabular-nums">{{ row.accuracy || '-' }} m</span></template>
          </el-table-column>
          <el-table-column prop="recorded_at" label="最近上报" min-width="180">
            <template #default="{ row }"><span class="tabular-nums">{{ row.recorded_at }}</span></template>
          </el-table-column>
        </el-table>
      </div>

      <div class="surface-card">
        <div class="surface-card-header">
          <span class="surface-card-title">快捷操作入口</span>
        </div>
        <div class="quick-list">
          <div
            v-for="item in quickLinks"
            :key="item.path"
            class="quick-item"
            @click="router.push(item.path)"
          >
            <div class="quick-icon" :style="{ background: item.color + '18', color: item.color }">
              <el-icon :size="17"><component :is="item.icon" /></el-icon>
            </div>
            <div class="quick-text">
              <div class="quick-title">{{ item.title }}</div>
              <div class="quick-desc">{{ item.desc }}</div>
            </div>
            <el-icon class="quick-arrow"><ArrowRight /></el-icon>
          </div>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.kpi-strip {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 16px;
}

.kpi-cell {
  background: #0c1926;
  border: 1px solid #183044;
  border-radius: 8px;
  padding: 18px 22px;
}

.kpi-label {
  font-size: 13px;
  color: #7b96a8;
  margin-bottom: 6px;
}

.kpi-value {
  font-size: 28px;
  font-weight: 600;
  color: #2dd4bf;
  line-height: 1.2;
}

.viz-grid {
  display: grid;
  grid-template-columns: minmax(0, 1.7fr) minmax(0, 1fr);
  gap: 14px;
}

.chart-wrap {
  position: relative;
  padding: 12px 16px;
  height: 290px;
}

.chart-canvas {
  width: 100%;
  height: 100%;
}

.chart-empty {
  position: absolute;
  inset: 0;
  display: flex;
  align-items: center;
  justify-content: center;
  color: #94a3b8;
  font-size: 13px;
  pointer-events: none;
  text-align: center;
  padding: 0 32px;
}

.bottom-grid {
  display: grid;
  grid-template-columns: minmax(0, 1.7fr) minmax(0, 1fr);
  gap: 14px;
}

.live-title {
  display: flex;
  align-items: center;
  gap: 8px;
}

.pulse-dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: #10b981;
  box-shadow: 0 0 0 4px rgba(16, 185, 129, 0.2);
}

.quick-list {
  padding: 12px 16px;
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.quick-item {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 12px;
  border-radius: 6px;
  border: 1px solid #162e42;
  background: #0a1724;
  cursor: pointer;
  transition: all 0.15s ease;
}

.quick-item:hover {
  background: #102436;
  border-color: #2dd4bf;
}

.quick-icon {
  width: 36px;
  height: 36px;
  border-radius: 8px;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}

.quick-text {
  flex: 1;
  min-width: 0;
}

.quick-title {
  font-size: 13.5px;
  font-weight: 600;
  color: #e6f1f5;
}

.quick-desc {
  font-size: 12px;
  color: #7b96a8;
}

.quick-arrow {
  color: #9ca3af;
}

@media (max-width: 1180px) {
  .kpi-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .viz-grid,
  .bottom-grid {
    grid-template-columns: 1fr;
  }
}
</style>
