<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Plus, Search } from '@element-plus/icons-vue'
import { venueApi } from '@/api/admin'
import type { Venue } from '@/types/api'
import TablePagination from '@/components/TablePagination.vue'
import { usePagination } from '@/composables/usePagination'

const loading = ref(false)
const list = ref<Venue[]>([])
const keyword = ref('')
const dialogVisible = ref(false)
const editingId = ref<number | null>(null)
const form = reactive({ name: '', address: '', latitude: 31.23041, longitude: 121.47371, status: 1 })

const filteredList = computed(() => {
  const kw = keyword.value.trim().toLowerCase()
  if (!kw) return list.value
  return list.value.filter((v) => v.name.toLowerCase().includes(kw) || v.address.toLowerCase().includes(kw))
})
const { page, pageSize, total, pagedData } = usePagination(filteredList)

async function loadData() {
  loading.value = true
  try {
    list.value = (await venueApi.list()) || []
  } finally {
    loading.value = false
  }
}

function openCreate() {
  editingId.value = null
  Object.assign(form, { name: '', address: '', latitude: 31.23041, longitude: 121.47371, status: 1 })
  dialogVisible.value = true
}

function openEdit(row: Venue) {
  editingId.value = row.id
  Object.assign(form, { name: row.name, address: row.address, latitude: row.latitude, longitude: row.longitude, status: row.status })
  dialogVisible.value = true
}

async function save() {
  if (editingId.value) {
    await venueApi.update(editingId.value, form)
  } else {
    await venueApi.create(form)
  }
  ElMessage.success('保存成功')
  dialogVisible.value = false
  await loadData()
}

async function remove(row: Venue) {
  await ElMessageBox.confirm(`确认删除场地「${row.name}」？`, '提示', { type: 'warning' })
  await venueApi.remove(row.id)
  ElMessage.success('已删除')
  await loadData()
}

onMounted(loadData)
</script>

<template>
  <div class="page-shell">
    <div class="page-banner">
      <div>
        <h2 class="page-banner-title">场地管理</h2>
        <p class="page-banner-sub">维护室内外定位场地基准坐标与地址信息</p>
      </div>
      <el-button type="primary" :icon="Plus" @click="openCreate">新增场地</el-button>
    </div>

    <div class="surface-card">
      <div class="surface-card-header">
        <el-input v-model="keyword" :prefix-icon="Search" placeholder="搜索场地名称或地址" clearable style="width: 260px" />
        <el-tag type="info" effect="plain">共 {{ filteredList.length }} 个场地</el-tag>
      </div>

      <el-table :data="pagedData" v-loading="loading" empty-text="暂无场地数据，点击右上角新增">
        <el-table-column prop="id" label="ID" width="80">
          <template #default="{ row }"><span class="mono-code">#{{ row.id }}</span></template>
        </el-table-column>
        <el-table-column prop="name" label="场地名称" min-width="160">
          <template #default="{ row }"><strong>{{ row.name }}</strong></template>
        </el-table-column>
        <el-table-column prop="address" label="详细地址" min-width="220" />
        <el-table-column label="基准坐标 (Lat, Lng)" width="220">
          <template #default="{ row }">
            <span class="mono-code tabular-nums">{{ row.latitude.toFixed(6) }}, {{ row.longitude.toFixed(6) }}</span>
          </template>
        </el-table-column>
        <el-table-column label="状态" width="100">
          <template #default="{ row }">
            <el-tag :type="row.status === 1 ? 'success' : 'info'" size="small">{{ row.status === 1 ? '启用' : '停用' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="150" fixed="right">
          <template #default="{ row }">
            <el-button link type="primary" @click="openEdit(row)">编辑</el-button>
            <el-button link type="danger" @click="remove(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
      <TablePagination v-model:page="page" v-model:page-size="pageSize" :total="total" />
    </div>

    <el-dialog v-model="dialogVisible" :title="editingId ? '编辑场地' : '新增场地'" width="480px">
      <el-form :model="form" label-position="top">
        <el-form-item label="场地名称"><el-input v-model="form.name" placeholder="例如：张江科学城 A 座" /></el-form-item>
        <el-form-item label="详细地址"><el-input v-model="form.address" placeholder="请输入场地地址" /></el-form-item>
        <el-row :gutter="14">
          <el-col :span="12">
            <el-form-item label="纬度 (Latitude)">
              <el-input-number v-model="form.latitude" :precision="6" :step="0.0001" style="width: 100%" />
            </el-form-item>
          </el-col>
          <el-col :span="12">
            <el-form-item label="经度 (Longitude)">
              <el-input-number v-model="form.longitude" :precision="6" :step="0.0001" style="width: 100%" />
            </el-form-item>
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
