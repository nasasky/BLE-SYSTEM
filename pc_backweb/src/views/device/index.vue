<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { Bell, Refresh, Promotion } from '@element-plus/icons-vue'
import { deviceApi } from '@/api/admin'
import type { AppDevice, AppMessage } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const activeTab = ref('devices')
const loading = ref(false)
const devices = ref<AppDevice[]>([])
const messages = ref<AppMessage[]>([])
const devicePager = usePagination(devices)
const msgPager = usePagination(messages)

const dialogVisible = ref(false)
const targetLabel = ref('全部租户成员')
const form = reactive({
  user_id: 0,
  device_id: 0,
  title: '',
  content: '',
  msg_type: 'notice',
})

async function loadData() {
  loading.value = true
  try {
    const [dRes, mRes] = await Promise.all([deviceApi.list(), deviceApi.messages()])
    devices.value = dRes || []
    messages.value = mRes || []
  } finally {
    loading.value = false
  }
}

function openBroadcast() {
  targetLabel.value = '当前租户全体成员'
  Object.assign(form, { user_id: 0, device_id: 0, title: '', content: '', msg_type: 'notice' })
  dialogVisible.value = true
}

function openSendToDevice(row: AppDevice) {
  targetLabel.value = `${row.nickname || row.username}（${row.platform} · ${row.model || row.device_key.slice(0, 8)}）`
  Object.assign(form, { user_id: row.user_id, device_id: row.id, title: '', content: '', msg_type: 'notice' })
  dialogVisible.value = true
}

async function send() {
  if (!form.title.trim() || !form.content.trim()) {
    ElMessage.warning('请填写标题和内容')
    return
  }
  await deviceApi.sendMessage(form)
  ElMessage.success('推送已发送（已入库并发布到 Redis 推送通道）')
  dialogVisible.value = false
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">终端设备与消息推送</h2>
        <p class="page-banner-sub">查看与账号绑定的 App 终端信息，并支持定向推送或全员广播消息</p>
      </div>
      <div style="display: flex; gap: 10px">
        <el-button :icon="Refresh" :loading="loading" @click="loadData">刷新</el-button>
        <el-button type="primary" :icon="Promotion" @click="openBroadcast">群发通知</el-button>
      </div>
    </div>

    <div class="surface-card">
      <div style="padding: 4px 20px 0">
        <el-tabs v-model="activeTab">
          <el-tab-pane :label="`已绑定终端 (${devices.length})`" name="devices" />
          <el-tab-pane :label="`推送记录 (${messages.length})`" name="messages" />
        </el-tabs>
      </div>

      <el-table v-if="activeTab === 'devices'" :data="devicePager.pagedData.value" v-loading="loading" empty-text="暂无已同步的 App 终端">
        <el-table-column label="关联账号" min-width="150">
          <template #default="{ row }">
            <strong>{{ row.nickname || row.username || `用户 #${row.user_id}` }}</strong>
            <div style="font-size: 12px; color: #6b7280">@{{ row.username }}</div>
          </template>
        </el-table-column>
        <el-table-column prop="platform" label="平台" width="100">
          <template #default="{ row }">
            <el-tag size="small" :type="row.platform === 'ios' ? 'info' : 'success'">
              {{ row.platform?.toUpperCase() || '-' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="model" label="设备型号" min-width="140">
          <template #default="{ row }">{{ row.model || '-' }}</template>
        </el-table-column>
        <el-table-column prop="os_version" label="系统版本" min-width="160" show-overflow-tooltip />
        <el-table-column prop="app_version" label="App 版本" width="100" />
        <el-table-column label="推送通道" width="110">
          <template #default="{ row }">
            <el-tag size="small" :type="row.push_token ? 'success' : 'warning'" effect="plain">
              {{ row.push_token ? 'Token 已就绪' : '站内推送' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="last_seen_at" label="最近活跃" min-width="180">
          <template #default="{ row }"><span class="tabular-nums">{{ row.last_seen_at }}</span></template>
        </el-table-column>
        <el-table-column label="操作" width="120" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" :icon="Bell" @click="openSendToDevice(row)">推送消息</el-button>
          </template>
        </el-table-column>
      </el-table>

      <el-table v-else :data="msgPager.pagedData.value" v-loading="loading" empty-text="暂无推送记录">
        <el-table-column prop="id" label="ID" width="80">
          <template #default="{ row }"><span class="mono-code">#{{ row.id }}</span></template>
        </el-table-column>
        <el-table-column label="目标" width="120">
          <template #default="{ row }">
            <el-tag size="small" :type="row.user_id === 0 ? 'warning' : 'primary'">
              {{ row.user_id === 0 ? '全员广播' : `用户 #${row.user_id}` }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="msg_type" label="类型" width="90">
          <template #default="{ row }">
            <el-tag size="small" effect="plain">{{ row.msg_type }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="title" label="标题" min-width="160">
          <template #default="{ row }"><strong>{{ row.title }}</strong></template>
        </el-table-column>
        <el-table-column prop="content" label="内容" min-width="240" show-overflow-tooltip />
        <el-table-column prop="created_at" label="发送时间" min-width="180">
          <template #default="{ row }"><span class="tabular-nums">{{ row.created_at }}</span></template>
        </el-table-column>
      </el-table>
      <TablePagination
        v-if="activeTab === 'devices'"
        v-model:page="devicePager.page.value"
        v-model:page-size="devicePager.pageSize.value"
        :total="devicePager.total.value"
      />
      <TablePagination
        v-else
        v-model:page="msgPager.page.value"
        v-model:page-size="msgPager.pageSize.value"
        :total="msgPager.total.value"
      />
    </div>

    <el-dialog v-model="dialogVisible" title="发送推送消息" width="480px">
      <el-form :model="form" label-position="top">
        <el-form-item label="推送目标">
          <el-input :model-value="targetLabel" disabled />
        </el-form-item>
        <el-form-item label="消息类型">
          <el-radio-group v-model="form.msg_type">
            <el-radio-button value="notice">通知</el-radio-button>
            <el-radio-button value="alert">告警</el-radio-button>
            <el-radio-button value="system">系统</el-radio-button>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="消息标题">
          <el-input v-model="form.title" placeholder="例如：巡检任务提醒" />
        </el-form-item>
        <el-form-item label="消息内容">
          <el-input v-model="form.content" type="textarea" :rows="3" placeholder="请输入推送正文..." />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :icon="Promotion" @click="send">立即发送</el-button>
      </template>
    </el-dialog>
  </div>
</template>
