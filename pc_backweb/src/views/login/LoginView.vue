<script setup lang="ts">
import { reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Compass, Lock, OfficeBuilding, User, Connection, MapLocation, Key } from '@element-plus/icons-vue'
import { authApi } from '@/api/admin'
import { useAuthStore } from '@/stores/auth'

const router = useRouter()
const auth = useAuthStore()
const loading = ref(false)
const form = reactive({
  tenant_code: 'default',
  username: '',
  password: '',
})

function fillPreset(type: 'platform' | 'tenant') {
  if (type === 'platform') {
    form.tenant_code = 'platform'
    form.username = 'admin'
    form.password = 'admin123'
  } else {
    form.tenant_code = 'default'
    form.username = 'demo'
    form.password = 'demo123'
  }
}

async function onSubmit() {
  if (!form.username || !form.password) {
    ElMessage.warning('请输入账号和密码')
    return
  }
  loading.value = true
  try {
    const res = await authApi.login(form)
    auth.setToken(res.token)
    auth.routesLoaded = false
    await router.replace('/')
  } finally {
    loading.value = false
  }
}
</script>

<template>
  <div class="login-page">
    <div class="hero-pane">
      <div class="hero-grid" />
      <div class="hero-content">
        <div class="hero-brand">
          <div class="brand-logo"><el-icon :size="20"><Compass /></el-icon></div>
          <span>寻迹 Spatial SaaS</span>
        </div>
        <h1>室内外一体化<br />空间定位运营平台</h1>
        <p class="hero-desc">
          面向园区、楼宇与企业的多租户定位管理控制台，融合 GPS 室外定位与 BLE 信标室内估算。
        </p>

        <div class="feature-list">
          <div class="feature-item">
            <el-icon class="f-icon"><Connection /></el-icon>
            <div>
              <div class="f-title">BLE 信标配置与云端下发</div>
              <div class="f-sub">Redis 缓存实时同步至 Flutter 移动端</div>
            </div>
          </div>
          <div class="feature-item">
            <el-icon class="f-icon"><MapLocation /></el-icon>
            <div>
              <div class="f-title">MongoDB 轨迹与实时监控</div>
              <div class="f-sub">支持多终端高频上报与历史轨迹查询</div>
            </div>
          </div>
          <div class="feature-item">
            <el-icon class="f-icon"><Key /></el-icon>
            <div>
              <div class="f-title">动态菜单与 SaaS RBAC</div>
              <div class="f-sub">平台超管与企业租户逻辑隔离、权限树下发</div>
            </div>
          </div>
        </div>
      </div>
    </div>

    <div class="form-pane">
      <div class="form-card">
        <h2>登录管理控制台</h2>
        <p class="form-sub">请输入租户编码与管理员账号</p>

        <el-form :model="form" label-position="top" size="large" @submit.prevent="onSubmit">
          <el-form-item label="租户编码">
            <el-input v-model="form.tenant_code" :prefix-icon="OfficeBuilding" placeholder="default 或 platform" />
          </el-form-item>
          <el-form-item label="账号">
            <el-input v-model="form.username" :prefix-icon="User" placeholder="请输入账号" />
          </el-form-item>
          <el-form-item label="密码">
            <el-input v-model="form.password" :prefix-icon="Lock" type="password" show-password placeholder="请输入密码" />
          </el-form-item>

          <el-button type="primary" native-type="submit" :loading="loading" class="submit-btn">
            立即登录
          </el-button>
        </el-form>

        <div class="preset-bar">
          <span>快捷填入：</span>
          <el-button size="small" @click="fillPreset('tenant')">企业租户 (demo)</el-button>
          <el-button size="small" @click="fillPreset('platform')">平台超管 (admin)</el-button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.login-page {
  min-height: 100vh;
  display: grid;
  grid-template-columns: 1.1fr 1fr;
  background: #f0f2f5;
}

.hero-pane {
  position: relative;
  background: linear-gradient(155deg, #0b1222 0%, #0f172a 55%, #0a3c3a 100%);
  color: #f8fafc;
  padding: 60px 64px;
  display: flex;
  align-items: center;
  overflow: hidden;
}

.hero-grid {
  position: absolute;
  inset: 0;
  background-image: linear-gradient(rgba(255, 255, 255, 0.03) 1px, transparent 1px),
    linear-gradient(90deg, rgba(255, 255, 255, 0.03) 1px, transparent 1px);
  background-size: 32px 32px;
}

.hero-content {
  position: relative;
  max-width: 480px;
}

.hero-brand {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  font-size: 16px;
  font-weight: 600;
  margin-bottom: 28px;
}

.brand-logo {
  width: 34px;
  height: 34px;
  border-radius: 8px;
  background: #0f7f75;
  display: flex;
  align-items: center;
  justify-content: center;
}

.hero-content h1 {
  margin: 0 0 16px;
  font-size: 34px;
  line-height: 1.25;
  font-weight: 700;
}

.hero-desc {
  margin: 0 0 36px;
  color: #94a3b8;
  font-size: 14.5px;
  line-height: 1.7;
}

.feature-list {
  display: flex;
  flex-direction: column;
  gap: 18px;
}

.feature-item {
  display: flex;
  align-items: flex-start;
  gap: 12px;
}

.f-icon {
  font-size: 20px;
  color: #2dd4bf;
  margin-top: 2px;
}

.f-title {
  font-size: 14px;
  font-weight: 600;
  color: #f1f5f9;
}

.f-sub {
  font-size: 12.5px;
  color: #94a3b8;
  margin-top: 2px;
}

.form-pane {
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 40px;
}

.form-card {
  width: 100%;
  max-width: 390px;
  background: #ffffff;
  border: 1px solid #e5e7eb;
  border-radius: 10px;
  padding: 34px 30px;
  box-shadow: 0 4px 18px rgba(15, 23, 42, 0.06);
}

.form-card h2 {
  margin: 0 0 6px;
  font-size: 21px;
  color: #111827;
}

.form-sub {
  margin: 0 0 24px;
  font-size: 13px;
  color: #6b7280;
}

.submit-btn {
  width: 100%;
  height: 42px;
  margin-top: 6px;
  font-weight: 600;
}

.preset-bar {
  margin-top: 20px;
  padding-top: 14px;
  border-top: 1px solid #f1f5f9;
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 12px;
  color: #6b7280;
  flex-wrap: wrap;
}

@media (max-width: 900px) {
  .login-page { grid-template-columns: 1fr; }
  .hero-pane { display: none; }
}
</style>
