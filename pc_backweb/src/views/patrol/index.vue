<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus, Refresh } from '@element-plus/icons-vue'
import { beaconApi, patrolApi, userApi } from '@/api/admin'
import type { Beacon, PatrolCheckin, PatrolPoint, PatrolTask, SysUser } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const activeTab = ref('tasks')
const loading = ref(false)
const points = ref<PatrolPoint[]>([])
const tasks = ref<PatrolTask[]>([])
const checkins = ref<PatrolCheckin[]>([])
const beacons = ref<Beacon[]>([])
const users = ref<SysUser[]>([])
const taskPager = usePagination(tasks)
const pointPager = usePagination(points)
const checkinPager = usePagination(checkins)

const pointDialog = ref(false)
const taskDialog = ref(false)
const pointForm = reactive({ name: '', beacon_id: 0, trigger_rssi: -75 })
const taskForm = reactive({ title: '', assignee_id: 0, point_ids: [] as number[], due_at: '' })

const userMap = computed(() => {
  const m = new Map<number, string>()
  for (const u of users.value) m.set(u.id, u.nickname || u.username)
  return m
})

const pointMap = computed(() => {
  const m = new Map<number, string>()
  for (const p of points.value) m.set(p.id, p.name)
  return m
})

function statusLabel(status: string) {
  if (status === 'completed') return { text: '已完成', type: 'success' as const }
  if (status === 'in_progress') return { text: '巡检中', type: 'primary' as const }
  if (status === 'overdue') return { text: '已漏检', type: 'danger' as const }
  return { text: '待开始', type: 'info' as const }
}

async function loadData() {
  loading.value = true
  try {
    const [pRes, tRes, cRes, bRes, uRes] = await Promise.all([
      patrolApi.points(),
      patrolApi.tasks(),
      patrolApi.checkins(),
      beaconApi.list(),
      userApi.list(),
    ])
    points.value = pRes || []
    tasks.value = tRes || []
    checkins.value = cRes || []
    beacons.value = bRes || []
    users.value = uRes || []
  } finally {
    loading.value = false
  }
}

function openCreatePoint() {
  Object.assign(pointForm, { name: '', beacon_id: beacons.value[0]?.id || 0, trigger_rssi: -75 })
  pointDialog.value = true
}

async function savePoint() {
  if (!pointForm.name || !pointForm.beacon_id) {
    ElMessage.warning('请填写巡检点名称并选择信标')
    return
  }
  await patrolApi.createPoint(pointForm)
  ElMessage.success('巡检点已创建')
  pointDialog.value = false
  await loadData()
}

async function deletePoint(row: PatrolPoint) {
  await ElMessageBox.confirm(`确认删除巡检点「${row.name}」？`, '提示', { type: 'warning' })
  await patrolApi.deletePoint(row.id)
  await loadData()
}

function openCreateTask() {
  const defaultDue = new Date(Date.now() + 2 * 3600 * 1000).toISOString().slice(0, 19).replace('T', ' ')
  Object.assign(taskForm, {
    title: '',
    assignee_id: users.value[0]?.id || 0,
    point_ids: points.value.map((p) => p.id),
    due_at: defaultDue,
  })
  taskDialog.value = true
}

async function saveTask() {
  if (!taskForm.title || !taskForm.assignee_id || !taskForm.point_ids.length) {
    ElMessage.warning('请填写标题、指派人员并选择巡检点')
    return
  }
  await patrolApi.createTask(taskForm)
  ElMessage.success('巡检任务已派发（逾期未完成将自动触发 FCM 漏检提醒）')
  taskDialog.value = false
  await loadData()
}

async function deleteTask(row: PatrolTask) {
  await ElMessageBox.confirm(`确认删除任务「${row.title}」？`, '提示', { type: 'warning' })
  await patrolApi.deleteTask(row.id)
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">巡检管理</h2>
        <p class="page-banner-sub">巡检点绑定信标 → 派发巡检任务 → 靠近自动打卡 → 逾期自动 FCM 漏检提醒</p>
      </div>
      <div style="display: flex; gap: 10px">
        <el-button :icon="Refresh" :loading="loading" @click="loadData">刷新</el-button>
        <el-button :icon="Plus" @click="openCreatePoint">新增巡检点</el-button>
        <el-button type="primary" :icon="Plus" @click="openCreateTask">派发巡检任务</el-button>
      </div>
    </div>

    <div class="surface-card">
      <div style="padding: 4px 20px 0">
        <el-tabs v-model="activeTab">
          <el-tab-pane :label="`巡检任务 (${tasks.length})`" name="tasks" />
          <el-tab-pane :label="`巡检点 (${points.length})`" name="points" />
          <el-tab-pane :label="`打卡记录 (${checkins.length})`" name="checkins" />
        </el-tabs>
      </div>

      <el-table v-if="activeTab === 'tasks'" :data="taskPager.pagedData.value" v-loading="loading" empty-text="暂无巡检任务">
        <el-table-column prop="title" label="任务名称" min-width="180">
          <template #default="{ row }"><strong>{{ row.title }}</strong></template>
        </el-table-column>
        <el-table-column label="指派人" width="130">
          <template #default="{ row }">{{ userMap.get(row.assignee_id) || `#${row.assignee_id}` }}</template>
        </el-table-column>
        <el-table-column label="进度" width="180">
          <template #default="{ row }">
            <el-progress
              :percentage="row.total_points ? Math.round((row.checked_points / row.total_points) * 100) : 0"
              :format="() => `${row.checked_points}/${row.total_points}`"
            />
          </template>
        </el-table-column>
        <el-table-column label="状态" width="100">
          <template #default="{ row }">
            <el-tag :type="statusLabel(row.status).type" size="small">{{ statusLabel(row.status).text }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="due_at" label="截止时间" min-width="180">
          <template #default="{ row }"><span class="tabular-nums">{{ row.due_at }}</span></template>
        </el-table-column>
        <el-table-column label="操作" width="100" fixed="right">
          <template #default="{ row }">
            <el-button link type="danger" @click="deleteTask(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <el-table v-else-if="activeTab === 'points'" :data="pointPager.pagedData.value" v-loading="loading" empty-text="暂无巡检点">
        <el-table-column prop="id" label="ID" width="80">
          <template #default="{ row }"><span class="mono-code">#{{ row.id }}</span></template>
        </el-table-column>
        <el-table-column prop="name" label="巡检点名称" min-width="160">
          <template #default="{ row }"><strong>{{ row.name }}</strong></template>
        </el-table-column>
        <el-table-column prop="device_id" label="绑定信标 ID" min-width="180">
          <template #default="{ row }"><span class="mono-code">{{ row.device_id }}</span></template>
        </el-table-column>
        <el-table-column label="触发打卡阈值" width="130">
          <template #default="{ row }"><span class="mono-code">≥ {{ row.trigger_rssi }} dBm</span></template>
        </el-table-column>
        <el-table-column label="操作" width="100" fixed="right">
          <template #default="{ row }">
            <el-button link type="danger" @click="deletePoint(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <el-table v-else :data="checkinPager.pagedData.value" v-loading="loading" empty-text="暂无打卡记录">
        <el-table-column label="巡检点" min-width="160">
          <template #default="{ row }">{{ pointMap.get(row.point_id) || `#${row.point_id}` }}</template>
        </el-table-column>
        <el-table-column label="打卡人" width="130">
          <template #default="{ row }">{{ userMap.get(row.user_id) || `#${row.user_id}` }}</template>
        </el-table-column>
        <el-table-column prop="device_id" label="信标 ID" min-width="170">
          <template #default="{ row }"><span class="mono-code">{{ row.device_id }}</span></template>
        </el-table-column>
        <el-table-column label="信号强度" width="110">
          <template #default="{ row }"><span class="mono-code">{{ row.rssi }} dBm</span></template>
        </el-table-column>
        <el-table-column prop="checked_in_at" label="打卡时间" min-width="180">
          <template #default="{ row }"><span class="tabular-nums">{{ row.checked_in_at }}</span></template>
        </el-table-column>
      </el-table>
      <TablePagination
        v-if="activeTab === 'tasks'"
        v-model:page="taskPager.page.value"
        v-model:page-size="taskPager.pageSize.value"
        :total="taskPager.total.value"
      />
      <TablePagination
        v-else-if="activeTab === 'points'"
        v-model:page="pointPager.page.value"
        v-model:page-size="pointPager.pageSize.value"
        :total="pointPager.total.value"
      />
      <TablePagination
        v-else
        v-model:page="checkinPager.page.value"
        v-model:page-size="checkinPager.pageSize.value"
        :total="checkinPager.total.value"
      />
    </div>

    <el-dialog v-model="pointDialog" title="新增巡检点" width="440px">
      <el-form :model="pointForm" label-position="top">
        <el-form-item label="巡检点名称"><el-input v-model="pointForm.name" placeholder="例如：A 栋 1 楼配电房" /></el-form-item>
        <el-form-item label="关联蓝牙信标">
          <el-select v-model="pointForm.beacon_id" style="width: 100%">
            <el-option v-for="b in beacons" :key="b.id" :label="`${b.name} (${b.device_id})`" :value="b.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="自动打卡信号阈值 (RSSI dBm)">
          <el-input-number v-model="pointForm.trigger_rssi" :min="-100" :max="-30" style="width: 100%" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="pointDialog = false">取消</el-button>
        <el-button type="primary" @click="savePoint">保存</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="taskDialog" title="派发巡检任务" width="460px">
      <el-form :model="taskForm" label-position="top">
        <el-form-item label="任务标题"><el-input v-model="taskForm.title" placeholder="例如：今日早班巡检" /></el-form-item>
        <el-form-item label="指派巡检人员">
          <el-select v-model="taskForm.assignee_id" style="width: 100%">
            <el-option v-for="u in users" :key="u.id" :label="u.nickname || u.username" :value="u.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="巡检点位">
          <el-select v-model="taskForm.point_ids" multiple style="width: 100%">
            <el-option v-for="p in points" :key="p.id" :label="p.name" :value="p.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="截止时间 (YYYY-MM-DD HH:mm:ss)">
          <el-input v-model="taskForm.due_at" placeholder="2026-12-26 18:00:00" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="taskDialog = false">取消</el-button>
        <el-button type="primary" @click="saveTask">派发任务</el-button>
      </template>
    </el-dialog>
  </div>
</template>
