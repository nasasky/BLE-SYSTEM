<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus } from '@element-plus/icons-vue'
import { menuApi } from '@/api/admin'
import type { SysMenu } from '@/types/api'

const loading = ref(false)
const menus = ref<SysMenu[]>([])
const dialogVisible = ref(false)
const editingId = ref<number | null>(null)
const form = reactive({
  parent_id: 0,
  type: 2,
  title: '',
  path: '',
  component: '',
  icon: 'Menu',
  perm_code: '',
  sort: 1,
  visible: true,
  scope: 'all' as 'all' | 'platform' | 'tenant',
})

async function loadData() {
  loading.value = true
  try {
    menus.value = (await menuApi.list()) || []
  } finally {
    loading.value = false
  }
}

function openCreate(parentId = 0) {
  editingId.value = null
  Object.assign(form, {
    parent_id: parentId,
    type: 2,
    title: '',
    path: '',
    component: '',
    icon: 'Menu',
    perm_code: '',
    sort: 1,
    visible: true,
    scope: 'all',
  })
  dialogVisible.value = true
}

function openEdit(row: SysMenu) {
  editingId.value = row.id
  Object.assign(form, row)
  dialogVisible.value = true
}

async function save() {
  if (editingId.value) {
    await menuApi.update(editingId.value, form)
  } else {
    await menuApi.create(form)
  }
  ElMessage.success('保存成功（刷新页面可重载动态路由）')
  dialogVisible.value = false
  await loadData()
}

async function remove(row: SysMenu) {
  await ElMessageBox.confirm(`确认删除菜单「${row.title}」？`, '提示', { type: 'warning' })
  await menuApi.remove(row.id)
  ElMessage.success('已删除')
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">动态菜单与权限点</h2>
        <p class="page-banner-sub">配置平台全局路由菜单、Vue 组件映射路径与按钮权限标识</p>
      </div>
      <el-button type="primary" :icon="Plus" @click="openCreate(0)">新增顶级菜单</el-button>
    </div>

    <div class="surface-card">
      <el-table :data="menus" row-key="id" default-expand-all v-loading="loading">
        <el-table-column prop="title" label="名称" width="190">
          <template #default="{ row }"><strong>{{ row.title }}</strong></template>
        </el-table-column>
        <el-table-column label="类型" width="90">
          <template #default="{ row }">
            <el-tag :type="row.type === 1 ? 'info' : row.type === 2 ? 'primary' : 'warning'" size="small">
              {{ row.type === 1 ? '目录' : row.type === 2 ? '菜单' : '按钮' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="路由路径" min-width="160">
          <template #default="{ row }"><span v-if="row.path" class="mono-code">{{ row.path }}</span><span v-else>-</span></template>
        </el-table-column>
        <el-table-column label="组件映射" min-width="160">
          <template #default="{ row }"><span v-if="row.component" class="mono-code">{{ row.component }}</span><span v-else>-</span></template>
        </el-table-column>
        <el-table-column label="权限标识" min-width="150">
          <template #default="{ row }"><span v-if="row.perm_code" class="mono-code">{{ row.perm_code }}</span><span v-else>-</span></template>
        </el-table-column>
        <el-table-column prop="scope" label="可见范围" width="95">
          <template #default="{ row }">
            <el-tag size="small" effect="plain">{{ row.scope }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="sort" label="排序" width="70" />
        <el-table-column label="操作" width="190" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openCreate(row.id)">加子项</el-button>
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </div>

    <el-dialog v-model="dialogVisible" :title="editingId ? '编辑菜单' : '新增菜单'" width="540px">
      <el-form :model="form" label-position="top">
        <el-form-item label="菜单类型">
          <el-radio-group v-model="form.type">
            <el-radio-button :value="1">目录</el-radio-button>
            <el-radio-button :value="2">菜单页面</el-radio-button>
            <el-radio-button :value="3">按钮权限</el-radio-button>
          </el-radio-group>
        </el-form-item>
        <el-row :gutter="14">
          <el-col :span="12"><el-form-item label="名称"><el-input v-model="form.title" /></el-form-item></el-col>
          <el-col :span="12"><el-form-item label="权限标识"><el-input v-model="form.perm_code" placeholder="beacon:list" /></el-form-item></el-col>
        </el-row>
        <el-row v-if="form.type !== 3" :gutter="14">
          <el-col :span="12"><el-form-item label="路由路径"><el-input v-model="form.path" placeholder="/location/beacon" /></el-form-item></el-col>
          <el-col v-if="form.type === 2" :span="12"><el-form-item label="组件路径"><el-input v-model="form.component" placeholder="beacon/index" /></el-form-item></el-col>
        </el-row>
        <el-row :gutter="14">
          <el-col :span="8"><el-form-item label="图标"><el-input v-model="form.icon" /></el-form-item></el-col>
          <el-col :span="8">
            <el-form-item label="作用域">
              <el-select v-model="form.scope" style="width: 100%">
                <el-option label="全部租户" value="all" />
                <el-option label="仅平台超管" value="platform" />
                <el-option label="仅租户" value="tenant" />
              </el-select>
            </el-form-item>
          </el-col>
          <el-col :span="8"><el-form-item label="排序"><el-input-number v-model="form.sort" style="width: 100%" /></el-form-item></el-col>
        </el-row>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="save">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>
