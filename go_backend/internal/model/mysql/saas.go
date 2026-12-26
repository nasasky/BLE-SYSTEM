package mysql

import "time"

type Tenant struct {
	ID         uint64     `gorm:"primaryKey;autoIncrement" json:"id"`
	Name       string     `gorm:"size:100;not null" json:"name"`
	Code       string     `gorm:"size:50;uniqueIndex;not null" json:"code"`
	Status     int8       `gorm:"default:1;not null" json:"status"` // 1: active, 0: disabled
	MaxUsers   int        `gorm:"default:50;not null" json:"max_users"`
	MaxBeacons int        `gorm:"default:500;not null" json:"max_beacons"`
	ExpireAt   *time.Time `json:"expire_at"`
	CreatedAt  time.Time  `json:"created_at"`
	UpdatedAt  time.Time  `json:"updated_at"`
}

type SysUser struct {
	ID           uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID     uint64    `gorm:"index:idx_tenant_user,priority:1;not null;default:0" json:"tenant_id"`
	Username     string    `gorm:"size:64;index:idx_tenant_user,priority:2;not null" json:"username"`
	PasswordHash string    `gorm:"size:255;not null" json:"-"`
	Nickname     string    `gorm:"size:64" json:"nickname"`
	Phone        string    `gorm:"size:32" json:"phone"`
	Email        string    `gorm:"size:100" json:"email"`
	Status       int8      `gorm:"default:1;not null" json:"status"`
	IsPlatform   bool      `gorm:"default:false;not null" json:"is_platform"`
	IsOwner      bool      `gorm:"default:false;not null" json:"is_owner"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
	Roles        []SysRole `gorm:"many2many:sys_user_roles;joinForeignKey:UserID;joinReferences:RoleID" json:"roles,omitempty"`
}

type SysRole struct {
	ID        uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID  uint64    `gorm:"index;not null;default:0" json:"tenant_id"`
	Name      string    `gorm:"size:64;not null" json:"name"`
	Code      string    `gorm:"size:64;not null" json:"code"`
	DataScope int8      `gorm:"default:1;not null" json:"data_scope"` // 1: all tenant data, 2: self only
	Status    int8      `gorm:"default:1;not null" json:"status"`
	Remark    string    `gorm:"size:255" json:"remark"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type SysMenu struct {
	ID        uint64     `gorm:"primaryKey;autoIncrement" json:"id"`
	ParentID  uint64     `gorm:"index;default:0;not null" json:"parent_id"`
	Type      int8       `gorm:"not null" json:"type"` // 1: dir, 2: menu, 3: button
	Title     string     `gorm:"size:64;not null" json:"title"`
	Path      string     `gorm:"size:128" json:"path"`
	Component string     `gorm:"size:128" json:"component"`
	Icon      string     `gorm:"size:64" json:"icon"`
	PermCode  string     `gorm:"size:128;index" json:"perm_code"`
	Sort      int        `gorm:"default:0;not null" json:"sort"`
	Visible   bool       `gorm:"default:true;not null" json:"visible"`
	Scope     string     `gorm:"size:20;default:'all';not null" json:"scope"` // all, platform, tenant
	CreatedAt time.Time  `json:"created_at"`
	UpdatedAt time.Time  `json:"updated_at"`
	Children  []*SysMenu `gorm:"-" json:"children,omitempty"`
}

type SysUserRole struct {
	UserID uint64 `gorm:"primaryKey"`
	RoleID uint64 `gorm:"primaryKey"`
}

type SysRoleMenu struct {
	RoleID uint64 `gorm:"primaryKey"`
	MenuID uint64 `gorm:"primaryKey"`
}
