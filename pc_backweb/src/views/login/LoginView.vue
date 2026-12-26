<script setup lang="ts">
import { reactive, ref } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { Compass, Lock, OfficeBuilding, User } from '@element-plus/icons-vue'
import loginHero from '@/assets/login-hero.jpg'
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
  <div class="tech-login">
    <!-- Left Advertising Hero Image Pane -->
    <div class="hero-pane">
      <img :src="loginHero" alt="寻迹空间定位" class="hero-img" />
      <div class="hero-overlay" />
      <div class="hero-caption">
        <div class="hero-brand">
          <div class="brand-icon"><el-icon :size="20"><Compass /></el-icon></div>
          <span>寻迹管理平台</span>
        </div>
        <h1>室内外融合定位 · 实时感知</h1>
        <p>GPS + BLE 蓝牙信标协同定位、轨迹追踪与 FCM 推送指挥中枢</p>
      </div>
    </div>

    <!-- Right Dark-Tech Form Pane -->
    <div class="form-pane">
      <div class="form-card">
        <div class="form-head">
          <h2>账号登录</h2>
          <p>请输入凭据进入管理控制台</p>
        </div>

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
            进入控制台
          </el-button>
        </el-form>

        <div class="preset-row">
          <span>快捷填入：</span>
          <el-button size="small" plain @click="fillPreset('tenant')">企业租户 (demo)</el-button>
          <el-button size="small" plain @click="fillPreset('platform')">平台管理员 (admin)</el-button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.tech-login {
  min-height: 100vh;
  display: grid;
  grid-template-columns: 1.35fr 1fr;
  background: #050f18;
}

.hero-pane {
  position: relative;
  overflow: hidden;
  background: #04131a;
}

.hero-img {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: center;
}

.hero-overlay {
  position: absolute;
  inset: 0;
  background: linear-gradient(
    90deg,
    rgba(4, 19, 26, 0.25) 0%,
    rgba(4, 19, 26, 0.35) 55%,
    rgba(5, 15, 24, 0.92) 100%
  ),
  linear-gradient(
    180deg,
    rgba(4, 19, 26, 0.35) 0%,
    rgba(4, 19, 26, 0.05) 50%,
    rgba(4, 19, 26, 0.85) 100%
  );
}

.hero-caption {
  position: absolute;
  left: 48px;
  right: 48px;
  bottom: 48px;
  z-index: 2;
}

.hero-brand {
  display: inline-flex;
  align-items: center;
  gap: 10px;
  margin-bottom: 16px;
  font-size: 17px;
  font-weight: 600;
  color: #e6f7f5;
}

.brand-icon {
  width: 34px;
  height: 34px;
  border-radius: 8px;
  background: rgba(20, 184, 166, 0.22);
  border: 1px solid rgba(45, 212, 191, 0.45);
  color: #2dd4bf;
  display: flex;
  align-items: center;
  justify-content: center;
}

.hero-caption h1 {
  margin: 0 0 10px;
  font-size: 32px;
  font-weight: 700;
  color: #f0fdfa;
  letter-spacing: 0.5px;
}

.hero-caption p {
  margin: 0;
  font-size: 14.5px;
  color: #a5c4ce;
}

.form-pane {
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 40px;
  background: radial-gradient(circle at 80% 15%, rgba(20, 184, 166, 0.12) 0%, transparent 50%), #06131f;
  border-left: 1px solid #132d3f;
}

.form-card {
  width: 100%;
  max-width: 380px;
  background: rgba(12, 25, 38, 0.85);
  backdrop-filter: blur(14px);
  border: 1px solid #1c3c52;
  border-radius: 12px;
  padding: 32px 28px;
}

.form-head {
  margin-bottom: 24px;
}

.form-head h2 {
  margin: 0 0 6px;
  font-size: 22px;
  font-weight: 600;
  color: #f0fdfa;
}

.form-head p {
  margin: 0;
  font-size: 13px;
  color: #7b96a8;
}

.submit-btn {
  width: 100%;
  height: 44px;
  margin-top: 8px;
  font-size: 15px;
  font-weight: 600;
  background: linear-gradient(90deg, #0d9488 0%, #14b8a6 100%);
  border: none;
}

.preset-row {
  margin-top: 20px;
  padding-top: 14px;
  border-top: 1px solid #183044;
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 12px;
  color: #7b96a8;
  flex-wrap: wrap;
}

@media (max-width: 900px) {
  .tech-login {
    grid-template-columns: 1fr;
  }
  .hero-pane {
    display: none;
  }
}
</style>
