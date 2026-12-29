<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus, Search } from '@element-plus/icons-vue'
import { roleApi, userApi } from '@/api/admin'
import type { SysRole, SysUser } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const loading = ref(false)
const users = ref<SysUser[]>([])
const roles = ref<SysRole[]>([])
const keyword = ref('')
const dialogVisible = ref(false)
const editingId = ref<number | null>(null)
const form = reactive({
  username: '',
  password: '',
  nickname: '',
  phone: '',
  email: '',
  status: 1,
  role_ids: [] as number[],
})

const filteredUsers = computed(() => {
  const kw = keyword.value.trim().toLowerCase()
  if (!kw) return users.value
  return users.value.filter(
    (u) => u.username.toLowerCase().includes(kw) || u.nickname.toLowerCase().includes(kw) || u.phone.includes(kw),
  )
})
const { page, pageSize, total, pagedData } = usePagination(filteredUsers)

async function loadData() {
  loading.value = true
  try {
    const [uRes, rRes] = await Promise.all([userApi.list(), roleApi.list()])
    users.value = uRes || []
    roles.value = rRes || []
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingId.value = null
  Object.assign(form, { username: '', password: '', nickname: '', phone: '', email: '', status: 1, role_ids: [] })
  dialogVisible.value = true
}

function openEdit(row: SysUser) {
  editingId.value = row.id
  Object.assign(form, {
    username: row.username,
    password: '',
    nickname: row.nickname,
    phone: row.phone,
    email: row.email,
    status: row.status,
    role_ids: (row.roles || []).map((r) => r.id),
  })
  dialogVisible.value = true
}

async function save() {
  if (editingId.value) {
    await userApi.update(editingId.value, form)
  } else {
    await userApi.create(form)
  }
  ElMessage.success('保存成功')
  dialogVisible.value = false
  await loadData()
}

async function remove(row: SysUser) {
  await ElMessageBox.confirm(`确认删除账号「${row.username}」？`, '提示', { type: 'warning' })
  await userApi.remove(row.id)
  ElMessage.success('已删除')
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">账号管理</h2>
        <p class="page-banner-sub">管理当前租户下的后台成员账号、启停状态与所属角色</p>
      </div>
      <el-button v-perm="'sys:user:manage'" type="primary" :icon="Plus" @click="openCreate">新增账号</el-button>
    </div>

    <div class="surface-card">
      <div class="surface-card-header">
        <el-input v-model="keyword" :prefix-icon="Search" placeholder="搜索用户名、昵称或手机号" clearable style="width: 260px" />
        <el-tag type="info" effect="plain">共 {{ filteredUsers.length }} 个账号</el-tag>
      </div>

      <el-table :data="pagedData" v-loading="loading">
        <el-table-column label="账号" min-width="180">
          <template #default="{ row }">
            <div style="display: flex; align-items: center; gap: 10px">
              <div class="mini-avatar">{{ (row.nickname || row.username).slice(0, 1).toUpperCase() }}</div>
              <div>
                <div style="font-weight: 600; color: #0f172a">
                  {{ row.nickname || row.username }}
                  <el-tag v-if="row.is_owner" size="small" type="warning" effect="plain" style="margin-left: 4px">主账号</el-tag>
                </div>
                <div style="font-size: 12px; color: #64748b">@{{ row.username }}</div>
              </div>
            </div>
          </template>
        </el-table-column>
        <el-table-column prop="phone" label="手机号" width="140">
          <template #default="{ row }"><span class="tabular-nums">{{ row.phone || '-' }}</span></template>
        </el-table-column>
        <el-table-column label="角色" min-width="180">
          <template #default="{ row }">
            <el-tag v-for="r in row.roles || []" :key="r.id" size="small" effect="light" style="margin-right: 6px">{{ r.name }}</el-tag>
            <span v-if="!row.roles?.length" style="color: #94a3b8; font-size: 12px">未分配</span>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="100">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">{{ row.status === 1 ? '启用' : '禁用' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="140" fixed="right">
          <template #default="{ row }">
            <el-button v-perm="'sys:user:manage'" link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button v-if="!row.is_owner" v-perm="'sys:user:manage'" link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
      <TablePagination v-model:page="page" v-model:page-size="pageSize" :total="total" />
    </div>

    <el-dialog v-model="dialogVisible" :title="editingId ? '编辑账号' : '新增账号'" width="500px">
      <el-form :model="form" label-position="top">
        <el-row :gutter="14">
          <el-col :span="12">
            <el-form-item label="用户名"><el-input v-model="form.username" :disabled="!!editingId" /></el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item :label="editingId ? '新密码（留空不改）' : '初始密码'">
              <el-input v-model="form.password" type="password" show-password />
            </el-form-item>
          </el-col>
        </el-row>
        <el-row :gutter="14">
          <el-col :span="12">
            <el-form-item label="昵称"><el-input v-model="form.nickname" /></el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="手机号"><el-input v-model="form.phone" /></el-form-item>
          </el-col>
        </el-row>
        <el-form-item label="分配角色">
          <el-select v-model="form.role_ids" multiple style="width: 100%" placeholder="选择角色">
            <el-option v-for="r in roles" :key="r.id" :label="r.name" :value="r.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="账号状态">
          <el-switch v-model="form.status" :active-value="1" :inactive-value="0" active-text="启用" inactive-text="禁用" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<style scoped>
.mini-avatar {
  width: 34px;
  height: 34px;
  border-radius: 50%;
  background: #eff6ff;
  color: #2563eb;
  font-weight: 700;
  font-size: 13px;
  display: flex;
  align-items: center;
  justify-content: center;
  flex-shrink: 0;
}
</style>
