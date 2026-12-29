<script setup lang="ts">
import { nextTick, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox, type ElTree } from 'element-plus'
import { Plus, Key } from '@element-plus/icons-vue'
import { menuApi, roleApi } from '@/api/admin'
import type { SysMenu, SysRole } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const loading = ref(false)
const roles = ref<SysRole[]>([])
const { page, pageSize, total, pagedData } = usePagination(roles)
const menuTree = ref<SysMenu[]>([])
const dialogVisible = ref(false)
const permDrawerVisible = ref(false)
const editingId = ref<number | null>(null)
const currentRole = ref<SysRole | null>(null)
const treeRef = ref<InstanceType<typeof ElTree>>()

const form = reactive({ name: '', code: '', data_scope: 1, status: 1, remark: '' })

async function loadData() {
  loading.value = true
  try {
    const [rRes, mRes] = await Promise.all([roleApi.list(), menuApi.list()])
    roles.value = rRes || []
    menuTree.value = mRes || []
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingId.value = null
  Object.assign(form, { name: '', code: '', data_scope: 1, status: 1, remark: '' })
  dialogVisible.value = true
}

function openEdit(row: SysRole) {
  editingId.value = row.id
  Object.assign(form, row)
  dialogVisible.value = true
}

async function saveRole() {
  if (editingId.value) {
    await roleApi.update(editingId.value, form)
  } else {
    await roleApi.create(form)
  }
  ElMessage.success('保存成功')
  dialogVisible.value = false
  await loadData()
}

async function openPermDrawer(row: SysRole) {
  currentRole.value = row
  permDrawerVisible.value = true
  const checkedIds = (await roleApi.getMenuIds(row.id)) || []
  await nextTick()
  treeRef.value?.setCheckedKeys(checkedIds, false)
}

async function savePerms() {
  if (!currentRole.value) return
  const checked = (treeRef.value?.getCheckedKeys() || []) as number[]
  const half = (treeRef.value?.getHalfCheckedKeys() || []) as number[]
  await roleApi.assignMenus(currentRole.value.id, [...checked, ...half])
  ElMessage.success('权限已更新（Redis 权限缓存已同步刷新）')
  permDrawerVisible.value = false
}

async function remove(row: SysRole) {
  await ElMessageBox.confirm(`确认删除角色「${row.name}」？`, '提示', { type: 'warning' })
  await roleApi.remove(row.id)
  ElMessage.success('已删除')
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">角色与权限管理</h2>
        <p class="page-banner-sub">为当前租户定义角色并按菜单树精细化分配页面与按钮权限</p>
      </div>
      <el-button v-perm="'sys:role:manage'" type="primary" :icon="Plus" @click="openCreate">新增角色</el-button>
    </div>

    <div class="surface-card">
      <el-table :data="pagedData" v-loading="loading">
        <el-table-column prop="id" label="ID" width="80">
          <template #default="{ row }"><span class="mono-code">#{{ row.id }}</span></template>
        </el-table-column>
        <el-table-column prop="name" label="角色名称" min-width="150">
          <template #default="{ row }"><strong>{{ row.name }}</strong></template>
        </el-table-column>
        <el-table-column prop="code" label="角色编码" min-width="160">
          <template #default="{ row }"><span class="mono-code">{{ row.code }}</span></template>
        </el-table-column>
        <el-table-column prop="remark" label="备注说明" min-width="220" />
        <el-table-column label="操作" width="230" fixed="right">
          <template #default="{ row }">
            <el-button v-perm="'sys:role:manage'" link type="primary" :icon="Key" @click="openPermDrawer(row)">分配权限</el-button>
            <el-button v-perm="'sys:role:manage'" link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button v-perm="'sys:role:manage'" link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
      <TablePagination v-model:page="page" v-model:page-size="pageSize" :total="total" />
    </div>

    <el-dialog v-model="dialogVisible" :title="editingId ? '编辑角色' : '新增角色'" width="440px">
      <el-form :model="form" label-position="top">
        <el-form-item label="角色名称"><el-input v-model="form.name" placeholder="例如：运维工程师" /></el-form-item>
        <el-form-item label="角色编码"><el-input v-model="form.code" placeholder="例如：ops_engineer" /></el-form-item>
        <el-form-item label="备注"><el-input v-model="form.remark" type="textarea" :rows="2" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="saveRole">保存</el-button>
      </template>
    </el-dialog>

    <el-drawer v-model="permDrawerVisible" :title="`分配权限 — ${currentRole?.name || ''}`" size="420px">
      <el-tree
        ref="treeRef"
        :data="menuTree"
        node-key="id"
        show-checkbox
        default-expand-all
        :props="{ label: 'title', children: 'children' }"
      />
      <template #footer>
        <el-button @click="permDrawerVisible = false">取消</el-button>
        <el-button type="primary" @click="savePerms">保存权限</el-button>
      </template>
    </el-drawer>
  </div>
</template>
