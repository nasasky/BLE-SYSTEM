<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import L from 'leaflet'
import 'leaflet/dist/leaflet.css'
import { Refresh, Aim, View } from '@element-plus/icons-vue'
import { beaconApi, monitorApi, venueApi } from '@/api/admin'
import type { Beacon, Venue } from '@/types/api'

const loading = ref(false)
const onlineList = ref<Record<string, string>[]>([])
const venues = ref<Venue[]>([])
const beacons = ref<Beacon[]>([])
// Cache last known terminal positions across auto-refreshes so markers never disappear.
const lastKnownByUser = new Map<string, Record<string, string>>()

const showBeacons = ref(true)
const showTerminals = ref(true)
const mode3D = ref(false)
const mapEl = ref<HTMLElement>()

let map: L.Map | null = null
let beaconLayer: L.LayerGroup | null = null
let terminalLayer: L.LayerGroup | null = null
let autoTimer: ReturnType<typeof setInterval> | null = null

const validOnline = computed(() =>
  onlineList.value.filter(
    (p) => Number.isFinite(Number(p.latitude)) && Number.isFinite(Number(p.longitude)) && Number(p.latitude) !== 0,
  ),
)

const liveCount = computed(() => validOnline.value.filter((p) => p.is_live !== 'false').length)
const historyCount = computed(() => validOnline.value.filter((p) => p.is_live === 'false').length)

const validBeacons = computed(() =>
  beacons.value.filter((b) => b.latitude !== 0 && b.longitude !== 0),
)

function initMap() {
  if (!mapEl.value || map) return
  map = L.map(mapEl.value, {
    center: [31.23041, 121.47371],
    zoom: 15,
    zoomControl: false,
    attributionControl: false,
  })
  L.control.zoom({ position: 'bottomleft' }).addTo(map)

  L.tileLayer('https://webrd0{s}.is.autonavi.com/appmaptile?lang=zh_cn&size=1&scale=1&style=8&x={x}&y={y}&z={z}', {
    maxZoom: 18,
    subdomains: ['1', '2', '3', '4'],
  }).addTo(map)

  beaconLayer = L.layerGroup().addTo(map)
  terminalLayer = L.layerGroup().addTo(map)
}

function escapeHtml(raw: string): string {
  return raw
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
}

function beaconIcon(b: Beacon, online: boolean) {
  const cls = online ? 'pin-beacon is-online' : 'pin-beacon is-offline'
  const label = escapeHtml(b.name)
  const sub = b.last_seen_at ? `${b.last_rssi}dBm` : '离线'
  return L.divIcon({
    className: 'custom-tech-icon',
    html: `
      <div class="${cls}">
        <div class="pin-label">
          <span class="pin-label-name">${label}</span>
          <span class="pin-label-sub">${sub}</span>
        </div>
        <div class="pin-stem"></div>
        <div class="pin-anchor">
          <span class="pin-wave"></span>
          <span class="pin-core"></span>
        </div>
      </div>
    `,
    iconSize: [0, 0],
    iconAnchor: [0, 0],
  })
}

function terminalIcon(p: Record<string, string>) {
  const isLive = p.is_live !== 'false'
  const isBle = p.source === 'ble'
  const cls = `${isBle ? 'pin-terminal is-ble' : 'pin-terminal is-gps'}${isLive ? '' : ' is-history'}`
  const uid = escapeHtml(p.user_id || '-')
  const src = isLive ? escapeHtml((p.source || 'GPS').toUpperCase()) : '上次记录'
  return L.divIcon({
    className: 'custom-tech-icon',
    html: `
      <div class="${cls}">
        <div class="pin-label">
          <span class="pin-label-name">终端 #${uid}</span>
          <span class="pin-label-sub">${src}</span>
        </div>
        <div class="pin-stem"></div>
        <div class="pin-anchor">
          ${isLive ? '<span class="pin-wave"></span><span class="pin-wave delay"></span>' : ''}
          <span class="pin-core"></span>
        </div>
      </div>
    `,
    iconSize: [0, 0],
    iconAnchor: [0, 0],
  })
}

function renderMarkers(fit = false) {
  if (!map || !beaconLayer || !terminalLayer) return
  beaconLayer.clearLayers()
  terminalLayer.clearLayers()

  const bounds: L.LatLngExpression[] = []

  if (showBeacons.value) {
    for (const b of validBeacons.value) {
      const online = !!(b.last_seen_at && Date.now() - new Date(b.last_seen_at).getTime() <= 10 * 60 * 1000)
      const batt = b.battery_mv ? `${(b.battery_mv / 1000).toFixed(2)} V` : '-'
      const temp = b.temperature_c != null ? `${b.temperature_c.toFixed(1)} °C` : '-'

      const marker = L.marker([b.latitude, b.longitude], { icon: beaconIcon(b, online) })
      marker.bindPopup(`
        <div class="tech-popup">
          <div class="tech-popup-head">
            <span class="badge ${online ? 'ok' : 'off'}">${online ? '在线' : '离线'}</span>
            <strong>${escapeHtml(b.name)}</strong>
          </div>
          <div class="tech-popup-row"><span>设备 ID</span><code>${escapeHtml(b.device_id)}</code></div>
          <div class="tech-popup-row"><span>登记坐标</span><span>${b.latitude.toFixed(6)}, ${b.longitude.toFixed(6)}</span></div>
          <div class="tech-popup-row"><span>最近信号</span><span>${b.last_seen_at ? `${b.last_rssi} dBm` : '未上报'}</span></div>
          <div class="tech-popup-row"><span>电量 / 温度</span><span>${batt} / ${temp}</span></div>
          ${b.last_seen_ip ? `<div class="tech-popup-row"><span>来源 IP</span><span>${escapeHtml(b.last_seen_ip)}</span></div>` : ''}
        </div>
      `)
      marker.addTo(beaconLayer)
      bounds.push([b.latitude, b.longitude])

      if (b.last_seen_lat && b.last_seen_lng) {
        L.polyline(
          [
            [b.latitude, b.longitude],
            [b.last_seen_lat, b.last_seen_lng],
          ],
          { color: '#fbbf24', weight: 2, dashArray: '5 6', opacity: 0.8 },
        ).addTo(beaconLayer)
      }
    }
  }

  if (showTerminals.value) {
    for (const p of validOnline.value) {
      const lat = Number(p.latitude)
      const lng = Number(p.longitude)
      const acc = Number(p.accuracy) || 15
      const isBle = p.source === 'ble'

      L.circle([lat, lng], {
        radius: Math.min(Math.max(acc, 6), 120),
        color: isBle ? '#a78bfa' : '#38bdf8',
        weight: 1.5,
        dashArray: '4 4',
        fillColor: isBle ? '#8b5cf6' : '#0ea5e9',
        fillOpacity: 0.14,
      }).addTo(terminalLayer)

      const marker = L.marker([lat, lng], { icon: terminalIcon(p) })
      const isLive = p.is_live !== 'false'
      marker.bindPopup(`
        <div class="tech-popup">
          <div class="tech-popup-head">
            <span class="badge ${isLive ? 'blue' : 'off'}">${isLive ? '实时在线' : '上次记录'}</span>
            <strong>终端 #${escapeHtml(p.user_id || '-')}</strong>
          </div>
          <div class="tech-popup-row"><span>定位来源</span><span>${escapeHtml((p.source || 'GPS').toUpperCase())}</span></div>
          <div class="tech-popup-row"><span>坐标</span><span>${lat.toFixed(6)}, ${lng.toFixed(6)}</span></div>
          <div class="tech-popup-row"><span>定位精度</span><span>±${acc.toFixed(1)} m</span></div>
          <div class="tech-popup-row"><span>更新时间</span><span>${escapeHtml(p.recorded_at || '-')}</span></div>
        </div>
      `)
      marker.addTo(terminalLayer)
      bounds.push([lat, lng])
    }
  }

  if (fit) {
    if (bounds.length > 0) {
      map.fitBounds(L.latLngBounds(bounds), { padding: [70, 70], maxZoom: 17 })
    } else if (venues.value.length > 0 && venues.value[0]?.latitude) {
      map.setView([venues.value[0].latitude, venues.value[0].longitude], 16)
    }
  }
}

function flyTo(lat: number, lng: number) {
  map?.flyTo([lat, lng], 18, { duration: 0.65 })
}

function toggle3D() {
  mode3D.value = !mode3D.value
  setTimeout(() => map?.invalidateSize(), 360)
}

async function loadData(fit = false) {
  loading.value = true
  try {
    const [onlineRes, venueRes, beaconRes] = await Promise.allSettled([
      monitorApi.online(),
      venueApi.list(),
      beaconApi.list(),
    ])
    if (onlineRes.status === 'fulfilled' && Array.isArray(onlineRes.value)) {
      const incoming = onlineRes.value
      const incomingIds = new Set<string>()
      for (const p of incoming) {
        const uid = p.user_id
        if (!uid) continue
        incomingIds.add(uid)
        lastKnownByUser.set(uid, p)
      }
      // Retain previous records marked as history if missing from current payload.
      for (const [uid, prev] of lastKnownByUser.entries()) {
        if (!incomingIds.has(uid)) {
          lastKnownByUser.set(uid, { ...prev, is_live: 'false' })
        }
      }
      onlineList.value = Array.from(lastKnownByUser.values())
    }
    if (venueRes.status === 'fulfilled' && venueRes.value) venues.value = venueRes.value
    if (beaconRes.status === 'fulfilled' && beaconRes.value) beacons.value = beaconRes.value
    renderMarkers(fit)
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  initMap()
  loadData(true)
  autoTimer = setInterval(() => loadData(false), 15000)
})

onBeforeUnmount(() => {
  if (autoTimer) clearInterval(autoTimer)
  map?.remove()
  map = null
})
</script>

<template>
  <div class="live-map-shell">
    <div class="map-stage" :class="{ 'is-3d': mode3D }">
      <div ref="mapEl" class="live-map-canvas" />
    </div>
    <div class="map-vignette" />

    <!-- Top Floating HUD -->
    <div class="map-hud-top">
      <div class="hud-stats">
        <div class="stat-pill">
          <span class="dot terminal" />
          <span>实时在线</span>
          <strong class="tabular-nums">{{ liveCount }}</strong>
        </div>
        <div class="stat-pill">
          <span class="dot history" />
          <span>上次记录</span>
          <strong class="tabular-nums">{{ historyCount }}</strong>
        </div>
        <div class="stat-pill">
          <span class="dot beacon" />
          <span>BLE 信标</span>
          <strong class="tabular-nums">{{ validBeacons.length }}</strong>
        </div>
        <div class="stat-pill">
          <span class="dot venue" />
          <span>场地</span>
          <strong class="tabular-nums">{{ venues.length }}</strong>
        </div>
      </div>

      <div class="hud-actions">
        <el-checkbox v-model="showTerminals" @change="renderMarkers(false)">终端</el-checkbox>
        <el-checkbox v-model="showBeacons" @change="renderMarkers(false)">信标</el-checkbox>
        <el-button size="small" :type="mode3D ? 'primary' : 'default'" :icon="View" @click="toggle3D">
          {{ mode3D ? '3D 视角' : '2D 视角' }}
        </el-button>
        <el-button size="small" :icon="Aim" @click="renderMarkers(true)">居中</el-button>
        <el-button size="small" type="primary" :icon="Refresh" :loading="loading" @click="loadData(false)">刷新</el-button>
      </div>
    </div>

    <!-- Right Floating Locator List -->
    <div class="map-hud-side">
      <div class="side-head">实时点位</div>
      <el-scrollbar class="side-scroll">
        <div v-if="!validOnline.length && !validBeacons.length" class="side-empty">
          暂无在线终端或信标坐标
        </div>

        <div
          v-for="p in validOnline"
          :key="`u_${p.user_id}`"
          class="side-item"
          @click="flyTo(Number(p.latitude), Number(p.longitude))"
        >
          <span class="dot" :class="p.is_live === 'false' ? 'history' : 'terminal'" />
          <div class="side-meta">
            <div class="side-title">终端 #{{ p.user_id }}</div>
            <div class="side-sub">
              {{ p.is_live === 'false' ? '上次记录' : (p.source || 'GPS').toUpperCase() }} · ±{{ Number(p.accuracy || 0).toFixed(0) }}m
            </div>
          </div>
        </div>

        <div
          v-for="b in validBeacons"
          :key="`b_${b.id}`"
          class="side-item"
          @click="flyTo(b.latitude, b.longitude)"
        >
          <span class="dot beacon" />
          <div class="side-meta">
            <div class="side-title">{{ b.name }}</div>
            <div class="side-sub">{{ b.last_seen_at ? `${b.last_rssi} dBm` : '未上报' }}</div>
          </div>
        </div>
      </el-scrollbar>
    </div>
  </div>
</template>

<style scoped>
.live-map-shell {
  position: relative;
  width: 100%;
  height: calc(100vh - 116px);
  min-height: 540px;
  border-radius: 10px;
  overflow: hidden;
  border: 1px solid rgba(45, 212, 191, 0.25);
  background: radial-gradient(circle at 50% 0%, #0b2438 0%, #050d17 70%);
}

.map-stage {
  position: absolute;
  inset: 0;
  transition: transform 0.45s cubic-bezier(0.22, 1, 0.36, 1);
  transform-origin: center 75%;
}

.map-stage.is-3d {
  transform: perspective(1000px) rotateX(28deg) scale(1.22);
}

.live-map-canvas {
  width: 100%;
  height: 100%;
  z-index: 1;
}

.live-map-canvas :deep(.leaflet-tile-pane) {
  filter: invert(92%) hue-rotate(185deg) saturate(1.15) brightness(0.76) contrast(1.18);
}

.map-vignette {
  position: absolute;
  inset: 0;
  pointer-events: none;
  z-index: 2;
  box-shadow: inset 0 0 110px rgba(4, 12, 22, 0.85), inset 0 -40px 60px rgba(4, 12, 22, 0.65);
}

.live-map-canvas :deep(.leaflet-control-zoom) {
  border: 1px solid rgba(45, 212, 191, 0.25) !important;
  border-radius: 8px !important;
  overflow: hidden;
}

.live-map-canvas :deep(.leaflet-control-zoom a) {
  background: rgba(8, 22, 36, 0.9);
  color: #cfe7f2;
  border-color: rgba(45, 212, 191, 0.16);
}

.live-map-canvas :deep(.leaflet-control-zoom a:hover) {
  background: rgba(20, 184, 166, 0.22);
  color: #2dd4bf;
}

/* Custom Glowing Holographic Markers */
.live-map-canvas :deep(.custom-tech-icon) {
  background: transparent;
  border: none;
}

.live-map-canvas :deep(.pin-beacon),
.live-map-canvas :deep(.pin-terminal) {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
  transform: translate(-50%, -100%);
  pointer-events: auto;
}

.live-map-canvas :deep(.pin-label) {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  white-space: nowrap;
  padding: 4px 10px;
  border-radius: 6px;
  background: rgba(6, 20, 34, 0.92);
  border: 1px solid rgba(45, 212, 191, 0.55);
  box-shadow: 0 6px 18px rgba(0, 0, 0, 0.5), 0 0 12px rgba(45, 212, 191, 0.22);
  font-size: 12px;
  color: #e6f7f5;
}

.live-map-canvas :deep(.pin-terminal .pin-label) {
  border-color: rgba(56, 189, 248, 0.65);
  box-shadow: 0 6px 18px rgba(0, 0, 0, 0.5), 0 0 14px rgba(56, 189, 248, 0.28);
}

.live-map-canvas :deep(.pin-beacon.is-offline .pin-label) {
  border-color: rgba(100, 116, 139, 0.5);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.45);
}

.live-map-canvas :deep(.pin-label-name) {
  font-weight: 600;
}

.live-map-canvas :deep(.pin-label-sub) {
  font-size: 10.5px;
  color: #2dd4bf;
  padding-left: 6px;
  border-left: 1px solid rgba(255, 255, 255, 0.14);
}

.live-map-canvas :deep(.pin-terminal .pin-label-sub) {
  color: #38bdf8;
}

.live-map-canvas :deep(.pin-beacon.is-offline .pin-label-sub) {
  color: #94a3b8;
}

.live-map-canvas :deep(.pin-stem) {
  width: 2px;
  height: 18px;
  background: linear-gradient(180deg, rgba(45, 212, 191, 0.9), rgba(45, 212, 191, 0.1));
}

.live-map-canvas :deep(.pin-terminal .pin-stem) {
  background: linear-gradient(180deg, rgba(56, 189, 248, 0.95), rgba(56, 189, 248, 0.1));
}

.live-map-canvas :deep(.pin-beacon.is-offline .pin-stem) {
  background: linear-gradient(180deg, rgba(148, 163, 184, 0.7), rgba(148, 163, 184, 0.1));
}

.live-map-canvas :deep(.pin-anchor) {
  position: relative;
  width: 14px;
  height: 14px;
  display: flex;
  align-items: center;
  justify-content: center;
}

.live-map-canvas :deep(.pin-core) {
  width: 11px;
  height: 11px;
  border-radius: 50%;
  background: #2dd4bf;
  border: 2px solid #ffffff;
  box-shadow: 0 0 14px rgba(45, 212, 191, 0.95);
  z-index: 2;
}

.live-map-canvas :deep(.pin-terminal .pin-core) {
  background: #38bdf8;
  box-shadow: 0 0 16px rgba(56, 189, 248, 0.95);
}

.live-map-canvas :deep(.pin-beacon.is-offline .pin-core) {
  background: #64748b;
  box-shadow: none;
}

.live-map-canvas :deep(.pin-wave) {
  position: absolute;
  width: 14px;
  height: 14px;
  border-radius: 50%;
  border: 2px solid rgba(45, 212, 191, 0.75);
  animation: radar-pulse 2.2s ease-out infinite;
}

.live-map-canvas :deep(.pin-terminal .pin-wave) {
  border-color: rgba(56, 189, 248, 0.8);
}

.live-map-canvas :deep(.pin-wave.delay) {
  animation-delay: 1.1s;
}

.live-map-canvas :deep(.pin-beacon.is-offline .pin-wave) {
  display: none;
}

@keyframes radar-pulse {
  0% {
    transform: scale(1);
    opacity: 0.9;
  }
  100% {
    transform: scale(3.4);
    opacity: 0;
  }
}

/* Dark Glass Popup */
.live-map-canvas :deep(.leaflet-popup-content-wrapper) {
  background: rgba(6, 18, 30, 0.94);
  border: 1px solid rgba(45, 212, 191, 0.4);
  border-radius: 8px;
  color: #e6f1f5;
  box-shadow: 0 12px 32px rgba(0, 0, 0, 0.6);
}

.live-map-canvas :deep(.leaflet-popup-tip) {
  background: rgba(6, 18, 30, 0.94);
}

.live-map-canvas :deep(.tech-popup) {
  min-width: 220px;
  font-size: 12.5px;
  line-height: 1.6;
}

.live-map-canvas :deep(.tech-popup-head) {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 8px;
  padding-bottom: 6px;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  font-size: 13.5px;
}

.live-map-canvas :deep(.tech-popup-head .badge) {
  font-size: 10.5px;
  padding: 1px 6px;
  border-radius: 4px;
  font-weight: 600;
}

.live-map-canvas :deep(.badge.ok) { background: rgba(45, 212, 191, 0.2); color: #2dd4bf; }
.live-map-canvas :deep(.badge.off) { background: rgba(148, 163, 184, 0.2); color: #94a3b8; }
.live-map-canvas :deep(.badge.blue) { background: rgba(56, 189, 248, 0.2); color: #38bdf8; }

.live-map-canvas :deep(.tech-popup-row) {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  color: #93b0c2;
}

.live-map-canvas :deep(.tech-popup-row span:last-child),
.live-map-canvas :deep(.tech-popup-row code) {
  color: #e6f7f5;
}

/* Floating HUD */
.map-hud-top {
  position: absolute;
  top: 14px;
  left: 14px;
  right: 14px;
  z-index: 500;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  pointer-events: none;
  flex-wrap: wrap;
}

.hud-stats,
.hud-actions {
  pointer-events: auto;
  display: flex;
  align-items: center;
  gap: 10px;
  background: rgba(6, 18, 30, 0.86);
  backdrop-filter: blur(14px);
  border: 1px solid rgba(45, 212, 191, 0.28);
  border-radius: 8px;
  padding: 8px 14px;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.35);
}

.stat-pill {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-size: 12.5px;
  color: #b8cdd9;
  padding-right: 10px;
  border-right: 1px solid #183044;
}

.stat-pill:last-child {
  padding-right: 0;
  border-right: none;
}

.stat-pill strong {
  color: #2dd4bf;
  font-size: 15px;
}

.dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  flex-shrink: 0;
}

.dot.terminal { background: #38bdf8; box-shadow: 0 0 8px rgba(56, 189, 248, 0.9); }
.dot.history { background: #94a3b8; }
.dot.beacon { background: #2dd4bf; box-shadow: 0 0 8px rgba(45, 212, 191, 0.85); }
.dot.venue { background: #a78bfa; }

.live-map-canvas :deep(.pin-terminal.is-history .pin-label) {
  border-color: rgba(148, 163, 184, 0.5);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.45);
}

.live-map-canvas :deep(.pin-terminal.is-history .pin-label-sub) {
  color: #94a3b8;
}

.live-map-canvas :deep(.pin-terminal.is-history .pin-stem) {
  background: linear-gradient(180deg, rgba(148, 163, 184, 0.7), rgba(148, 163, 184, 0.1));
}

.live-map-canvas :deep(.pin-terminal.is-history .pin-core) {
  background: #94a3b8;
  box-shadow: none;
}

.map-hud-side {
  position: absolute;
  top: 72px;
  right: 14px;
  width: 224px;
  max-height: calc(100% - 94px);
  z-index: 500;
  background: rgba(6, 18, 30, 0.86);
  backdrop-filter: blur(14px);
  border: 1px solid rgba(45, 212, 191, 0.22);
  border-radius: 8px;
  display: flex;
  flex-direction: column;
  overflow: hidden;
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.35);
}

.side-head {
  padding: 10px 14px;
  font-size: 12.5px;
  font-weight: 600;
  color: #e6f1f5;
  border-bottom: 1px solid #183044;
}

.side-scroll {
  max-height: 420px;
  padding: 6px;
}

.side-empty {
  padding: 20px 12px;
  text-align: center;
  font-size: 12px;
  color: #7b96a8;
}

.side-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 8px 10px;
  border-radius: 6px;
  cursor: pointer;
  transition: background 0.15s;
}

.side-item:hover {
  background: rgba(45, 212, 191, 0.14);
}

.side-meta { min-width: 0; }
.side-title { font-size: 12.5px; font-weight: 600; color: #e6f1f5; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.side-sub { font-size: 11px; color: #7b96a8; }
</style>
