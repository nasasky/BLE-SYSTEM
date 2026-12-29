<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { Plus } from '@element-plus/icons-vue'
import { tenantApi } from '@/api/admin'
import type { Tenant } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const loading = ref(false)
const list = ref<Tenant[]>([])
const { page, pageSize, total, pagedData } = usePagination(list)
const dialogVisible = ref(false)
const form = reactive({
  name: '',
  code: '',
  max_users: 50,
  max_beacons: 500,
  admin_username: '',
  admin_password: '',
})

async function loadData() {
  loading.value = true
  try {
    list.value = (await tenantApi.list()) || []
  } finally {
    loading.value = false
  }
}

async function createTenant() {
  await tenantApi.create(form)
  ElMessage.success('租户开通成功')
  dialogVisible.value = false
  await loadData()
}

async function toggleStatus(row: Tenant) {
  const nextStatus = row.status === 1 ? 0 : 1
  await tenantApi.update(row.id, { ...row, status: nextStatus })
  ElMessage.success('状态已更新')
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">租户管理</h2>
        <p class="page-banner-sub">开通企业租户、配置账号/信标配额与启停状态</p>
      </div>
      <el-button type="primary" :icon="Plus" @click="dialogVisible = true">开通新租户</el-button>
    </div>

    <div class="surface-card">
      <el-table :data="pagedData" v-loading="loading">
        <el-table-column prop="id" label="ID" width="80">
          <template #default="{ row }"><span class="mono-code">#{{ row.id }}</span></template>
        </el-table-column>
        <el-table-column prop="name" label="企业名称" min-width="180">
          <template #default="{ row }"><strong>{{ row.name }}</strong></template>
        </el-table-column>
        <el-table-column prop="code" label="租户编码" min-width="130">
          <template #default="{ row }"><span class="mono-code">{{ row.code }}</span></template>
        </el-table-column>
        <el-table-column prop="max_users" label="账号配额" width="110">
          <template #default="{ row }"><span class="tabular-nums">{{ row.max_users }}</span></template>
        </el-table-column>
        <el-table-column prop="max_beacons" label="信标配额" width="110">
          <template #default="{ row }"><span class="tabular-nums">{{ row.max_beacons }}</span></template>
        </el-table-column>
        <el-table-column label="状态" width="100">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'danger'" size="small">{{ row.status === 1 ? '正常' : '停用' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="120" fixed="right">
          <template #default="{ row }">
            <el-button link :type="row.status === 1 ? 'danger' : 'success'" @click="toggleStatus(row)">
              {{ row.status === 1 ? '停用' : '启用' }}
            </el-button>
          </template>
        </el-table-column>
      </el-table>
      <TablePagination v-model:page="page" v-model:page-size="pageSize" :total="total" />
    </div>

    <el-dialog v-model="dialogVisible" title="开通新租户" width="500px">
      <el-form :model="form" label-position="top">
        <el-row :gutter="14">
          <el-col :span="12"><el-form-item label="企业名称"><el-input v-model="form.name" placeholder="例如：星图科技" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="租户编码"><el-input v-model="form.code" placeholder="如 acme" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="14">
          <el-col :span="12"><el-form-item label="账号配额"><el-input-number v-model="form.max_users" style="width: 100%" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="信标配额"><el-input-number v-model="form.max_beacons" style="width: 100%" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="14">
          <el-col :span="12"><el-form-item label="初始管理员账号"><el-input v-model="form.admin_username" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="初始密码"><el-input v-model="form.admin_password" type="password" show-password /></el-form-item></el-col>
        </el-row>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="createTenant">确认开通</el-button>
      </template>
    </el-dialog>
  </div>
</template>
