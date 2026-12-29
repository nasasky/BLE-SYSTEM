# 寻迹（Xunji）— 室内外融合定位与设备管理平台

> 融合 **室外 GPS + 室内 BLE 蓝牙信标**，提供从移动端采集、Go 多库后端、FCM 系统级推送到 PC 暗色科技感实时地图监控平台的完整闭环。

![寻迹系统架构总览](docs/architecture_overview.jpg)

---

## 一、核心应用场景

1. **园区 / 物业 / 工厂巡检**：信标自动打卡防作弊，实时在岗轨迹监控，逾期未完成自动触发 FCM 漏检告警。
2. **仓储 / 医疗 / 工地资产追踪**：手机路过自动上报信标位置、信号强度、电量与温度，超范围触发疑似移位告警。
3. **人员安全看护**：室内外连续位置追踪，支持异常停留、越界与低电量实时提醒。
4. **展馆 / 商场 / 景区导览**：室内区域感知，靠近信标触发讲解、活动与定点通知推送。

---

## 二、项目结构

```text
flutter-map/
├── app_font/                  # Flutter 移动端（GPS + BLE 扫描 / 绑定 / 智能上报 / FCM / 消息中心）
│   └── lib/
│       ├── models/            # Beacon / PositionFix 模型
│       ├── screens/           # 启动页 / 登录页 / 地图首页 / 设备与详情页 / 轨迹页 / 我的 / 消息中心
│       └── services/          # ApiClient (/api/v1/app/*) / LocationRepository / PushService (FCM)
├── go_backend/                # Go 后端服务（Gin + GORM + MongoDB Driver v2 + go-redis/v9 + FCM HTTP v1）
│   ├── cmd/server/main.go     # 入口（自动迁移建表、索引、启动逾期巡检告警任务）
│   ├── configs/               # config.yaml / firebase-service-account.json（已加入 .gitignore）
│   └── internal/
│       ├── handler/admin/     # 管理平台接口处理器（鉴权 / RBAC / 场地 / 信标 / 巡检 / 设备推送）
│       ├── handler/app/       # App 端接口处理器（登录 / 信标绑定解绑 / 智能观测 / 自动打卡 / 轨迹 / 消息）
│       ├── middleware/        # JWT + ClientType 双端强隔离 + Redis 缓存 RBAC 权限校验
│       ├── model/mysql/       # MySQL 实体与自动迁移种子数据
│       ├── model/mongo/       # MongoDB 时序集合（position_tracks / beacon_report_logs）
│       ├── pkg/               # db / jwt / fcm / notify / response
│       └── router/            # admin_router.go 与 app_router.go 独立拆分
├── pc_backweb/                # PC 管理平台（Vue 3 + TypeScript + Pinia + Element Plus + Leaflet）
│   └── src/
│       ├── api/               # 强类型接口封装
│       ├── components/        # 通用分页组件 TablePagination
│       ├── composables/       # usePagination 分页 Hook
│       ├── layouts/           # 深色科技感导航 + 多标签 Tab 栏
│       ├── router/            # 基于后端菜单树的动态路由挂载
│       ├── stores/            # Pinia（auth / tabs）
│       └── views/             # 登录(含广告图) / 实时地图(2D/3D) / 场地 / 信标与上报记录 / 巡检 / 轨迹 / 终端与推送 / 系统与租户
└── docs/
    └── architecture_overview.jpg
```

---

## 三、存储与推送架构分工

| 组件 | 职责 |
| :--- | :--- |
| **MySQL** | 多租户 (`tenants`)、账号/角色/动态菜单 (`sys_users` / `sys_roles` / `sys_menus`)、场地与楼层 (`venues` / `floors`)、信标台账与最新观测快照 (`beacons`)、App 终端绑定 (`app_devices`)、站内消息 (`app_messages`)、巡检 (`patrol_points` / `patrol_tasks` / `patrol_checkins`) |
| **MongoDB** | 高频时序轨迹点 (`position_tracks`)、历史信标上报流水 (`beacon_report_logs`，含距离、上报人、触发原因、电量、温度、IP) |
| **Redis** | 终端 5 分钟实时位置缓存（`t:{tenant_id}:pos:latest:*`）、信标列表缓存、RBAC 权限码缓存、实时推送事件通道 (`t:{tenant_id}:push`) |
| **FCM HTTP v1** | 系统级锁屏/通知栏消息推送（支持定向推送、全员广播、巡检漏检提醒、信标低电量与疑似移位告警） |

---

## 四、已实现核心亮点

- **双端路由强隔离**：管理平台 `/api/v1/admin/*` 与移动端 `/api/v1/app/*` 独立文件管理，JWT 强制校验 `client_type`，严禁跨端混用 Token。
- **多租户与动态 RBAC**：平台管理员与企业租户逻辑隔离；动态菜单树、按钮级 `v-perm` 指令、角色权限抽屉配置、Redis 权限缓存即时失效。
- **App 免填租户 & 静默登录**：后端自动按账号识别归属租户；登录成功后本地持久化 Token，下次启动静默直达地图首页。
- **BLE 协议深度解析**：
  - 自动解析 **iBeacon**（UUID / Major / Minor / TxPower）与 **Eddystone-UID / TLM**（Namespace / Instance / 电池电压 / 温度 / 广播帧数 / 运行时长）。
  - 对异常 `TxPower`（如未校准的 `-24 dBm`）做 `[-95, -40]` 合理范围兜底，Eddystone `0m` 功率自动 `-41 dBm` 换算，采用室内路径损耗参数 `n=2.5`。
- **智能事件驱动信标上报**：首次出现立即上报（0 延迟）、信号显著变化（`|ΔRSSI| ≥ 5 dBm`）触发上报、静止状态 30s 心跳保活。
- **双业务闭环**：
  - **巡检闭环**：巡检点绑定信标 → 派发任务 → App 靠近自动打卡 → 后台每分钟扫描逾期任务自动触发 **FCM 漏检提醒**。
  - **资产防丢闭环**：信标低电量（`< 2.4V`）或疑似移位（偏离登记点 `> 100m` 且定位精度 `< 50m`）自动触发 **FCM 告警**（30 分钟冷却防刷屏）。
- **PC 暗色科技感实时地图**：免 Key 高德暗色瓦片、2D/3D 透视切换、自定义发光雷达脉冲打点、离线自动保留「上次记录」、全站 8 个列表页（11 张表格）统一分页。

---

## 五、快速启动

### 1. 启动 Go 后端（`air` 热启动）
```powershell
cd d:\mycode\flutter-map\go_backend
# 首次运行前确保 configs/config.yaml 已配置 MySQL / MongoDB / Redis / FCM
air
```
默认监听 `0.0.0.0:8080`，启动时自动打印本机局域网 App 接口地址（如 `http://192.168.31.231:8080/api/v1/app`）。

### 2. 启动 PC 管理平台
```powershell
cd d:\mycode\flutter-map\pc_backweb
npm install
npm run dev
```
访问 `http://localhost:5173`。

### 3. 运行 Flutter 移动端
```powershell
cd d:\mycode\flutter-map\app_font
flutter pub get
flutter run
```
真机调试可在登录页右上角设置局域网后端地址（例如 `http://192.168.31.231:8080/api/v1/app`）。

### 默认演示账号
| 端 | 租户编码 | 账号 | 密码 | 说明 |
| :--- | :--- | :--- | :--- | :--- |
| PC 管理平台 | `platform`（或留空） | `admin` | `admin123` | 平台超级管理员（可管租户与菜单） |
| PC 管理平台 / App | `default` | `demo` | `demo123` | 企业管理员（App 端无需填租户编码） |

---

## 六、品牌视觉资源

![寻迹品牌海报](app_font/assets/branding/splash_cover.jpg)
