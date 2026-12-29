import request from './request'
import type {
  AppDevice,
  AppMessage,
  Beacon,
  BeaconReportLog,
  PatrolCheckin,
  PatrolPoint,
  PatrolTask,
  PositionTrack,
  ProfileResponse,
  SysMenu,
  SysRole,
  SysUser,
  Tenant,
  Venue,
} from '@/types/api'

export const authApi = {
  login: (data: { tenant_code: string; username: string; password: string }) =>
    request.post<never, { token: string }>('/admin/auth/login', data),
  profile: () => request.get<never, ProfileResponse>('/admin/auth/profile'),
}

export const menuApi = {
  list: () => request.get<never, SysMenu[]>('/admin/menus'),
  create: (data: Partial<SysMenu>) => request.post<never, SysMenu>('/admin/menus', data),
  update: (id: number, data: Partial<SysMenu>) => request.put<never, void>(`/admin/menus/${id}`, data),
  remove: (id: number) => request.delete<never, void>(`/admin/menus/${id}`),
}

export const roleApi = {
  list: () => request.get<never, SysRole[]>('/admin/roles'),
  create: (data: Partial<SysRole>) => request.post<never, SysRole>('/admin/roles', data),
  update: (id: number, data: Partial<SysRole>) => request.put<never, void>(`/admin/roles/${id}`, data),
  remove: (id: number) => request.delete<never, void>(`/admin/roles/${id}`),
  getMenuIds: (id: number) => request.get<never, number[]>(`/admin/roles/${id}/menus`),
  assignMenus: (id: number, menu_ids: number[]) => request.put<never, void>(`/admin/roles/${id}/menus`, { menu_ids }),
}

export const userApi = {
  list: () => request.get<never, SysUser[]>('/admin/users'),
  create: (data: Record<string, unknown>) => request.post<never, SysUser>('/admin/users', data),
  update: (id: number, data: Record<string, unknown>) => request.put<never, void>(`/admin/users/${id}`, data),
  remove: (id: number) => request.delete<never, void>(`/admin/users/${id}`),
}

export const tenantApi = {
  list: () => request.get<never, Tenant[]>('/admin/tenants'),
  create: (data: Record<string, unknown>) => request.post<never, Tenant>('/admin/tenants', data),
  update: (id: number, data: Partial<Tenant>) => request.put<never, void>(`/admin/tenants/${id}`, data),
}

export const venueApi = {
  list: () => request.get<never, Venue[]>('/admin/venues'),
  create: (data: Partial<Venue>) => request.post<never, Venue>('/admin/venues', data),
  update: (id: number, data: Partial<Venue>) => request.put<never, void>(`/admin/venues/${id}`, data),
  remove: (id: number) => request.delete<never, void>(`/admin/venues/${id}`),
}

export const beaconApi = {
  list: (venue_id?: number) => request.get<never, Beacon[]>('/admin/beacons', { params: { venue_id } }),
  reports: (params?: { device_id?: string; user_id?: number }) =>
    request.get<never, BeaconReportLog[]>('/admin/beacons/reports', { params }),
  create: (data: Partial<Beacon>) => request.post<never, Beacon>('/admin/beacons', data),
  update: (id: number, data: Partial<Beacon>) => request.put<never, void>(`/admin/beacons/${id}`, data),
  remove: (id: number) => request.delete<never, void>(`/admin/beacons/${id}`),
}

export const monitorApi = {
  online: () => request.get<never, Record<string, string>[]>('/admin/monitor/online'),
  tracks: (params?: { user_id?: number; start?: string }) =>
    request.get<never, PositionTrack[]>('/admin/tracks', { params }),
}

export const deviceApi = {
  list: () => request.get<never, AppDevice[]>('/admin/devices'),
  messages: () => request.get<never, AppMessage[]>('/admin/messages'),
  sendMessage: (data: { user_id: number; device_id?: number; title: string; content: string; msg_type: string }) =>
    request.post<never, AppMessage>('/admin/messages/send', data),
}

export const patrolApi = {
  points: () => request.get<never, PatrolPoint[]>('/admin/patrol/points'),
  createPoint: (data: Partial<PatrolPoint>) => request.post<never, PatrolPoint>('/admin/patrol/points', data),
  deletePoint: (id: number) => request.delete<never, void>(`/admin/patrol/points/${id}`),
  tasks: () => request.get<never, PatrolTask[]>('/admin/patrol/tasks'),
  createTask: (data: { title: string; assignee_id: number; point_ids: number[]; due_at: string }) =>
    request.post<never, PatrolTask>('/admin/patrol/tasks', data),
  deleteTask: (id: number) => request.delete<never, void>(`/admin/patrol/tasks/${id}`),
  checkins: () => request.get<never, PatrolCheckin[]>('/admin/patrol/checkins'),
}
