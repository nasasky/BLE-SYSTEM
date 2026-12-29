export interface Tenant {
  id: number
  name: string
  code: string
  status: number
  max_users: number
  max_beacons: number
  expire_at?: string | null
  created_at?: string
}

export interface SysRole {
  id: number
  tenant_id: number
  name: string
  code: string
  data_scope: number
  status: number
  remark: string
}

export interface SysUser {
  id: number
  tenant_id: number
  username: string
  nickname: string
  phone: string
  email: string
  status: number
  is_platform: boolean
  is_owner: boolean
  roles?: SysRole[]
}

export interface SysMenu {
  id: number
  parent_id: number
  type: number // 1: dir, 2: menu, 3: button
  title: string
  path: string
  component: string
  icon: string
  perm_code: string
  sort: number
  visible: boolean
  scope: 'all' | 'platform' | 'tenant'
  children?: SysMenu[]
}

export interface ProfileResponse {
  user: SysUser
  tenant: Tenant | null
  menus: SysMenu[]
  permissions: string[]
}

export interface Venue {
  id: number
  tenant_id: number
  name: string
  address: string
  latitude: number
  longitude: number
  status: number
}

export interface Beacon {
  id: number
  tenant_id: number
  venue_id: number
  floor_id: number
  device_id: string
  name: string
  advertised_name: string
  latitude: number
  longitude: number
  tx_power: number
  status: number
  last_seen_at?: string | null
  last_seen_by?: number
  last_rssi?: number
  last_seen_lat?: number
  last_seen_lng?: number
  last_seen_acc?: number
  last_seen_ip?: string
  battery_mv?: number
  temperature_c?: number | null
}

export interface BeaconReportLog {
  id: string
  beacon_id: number
  beacon_name: string
  device_id: string
  user_id: number
  username: string
  nickname: string
  rssi: number
  tx_power: number
  distance_m: number
  latitude: number
  longitude: number
  accuracy: number
  battery_mv: number
  temperature_c?: number | null
  client_ip: string
  reason: 'first_seen' | 'signal_change' | 'heartbeat' | string
  reported_at: string
}

export interface PositionTrack {
  id: string
  tenant_id: number
  user_id: number
  source: string
  latitude: number
  longitude: number
  accuracy_meters: number
  confidence: number
  beacon_count: number
  recorded_at: string
}

export interface AppDevice {
  id: number
  tenant_id: number
  user_id: number
  username: string
  nickname: string
  device_key: string
  platform: string
  model: string
  os_version: string
  app_version: string
  push_token: string
  last_seen_at: string
}

export interface AppMessage {
  id: number
  tenant_id: number
  user_id: number
  device_id: number
  title: string
  content: string
  msg_type: 'notice' | 'alert' | 'system'
  sender_id: number
  is_read: boolean
  created_at: string
}

export interface PatrolPoint {
  id: number
  venue_id: number
  beacon_id: number
  device_id: string
  name: string
  trigger_rssi: number
}

export interface PatrolTask {
  id: number
  title: string
  assignee_id: number
  point_ids: string
  due_at: string
  status: 'pending' | 'in_progress' | 'completed' | 'overdue'
  total_points: number
  checked_points: number
}

export interface PatrolCheckin {
  id: number
  task_id: number
  point_id: number
  user_id: number
  device_id: string
  rssi: number
  checked_in_at: string
}
