package mysql

import (
	"golang.org/x/crypto/bcrypt"
	"gorm.io/gorm"
)

func AutoMigrateAndSeed(db *gorm.DB) error {
	if err := db.AutoMigrate(
		&Tenant{},
		&SysUser{},
		&SysRole{},
		&SysMenu{},
		&SysUserRole{},
		&SysRoleMenu{},
		&Venue{},
		&Floor{},
		&Beacon{},
		&AppDevice{},
		&AppMessage{},
		&PatrolPoint{},
		&PatrolTask{},
		&PatrolCheckin{},
	); err != nil {
		return err
	}

	ensureDevicePushMenu(db)
	ensurePatrolMenu(db)

	var menuCount int64
	if err := db.Model(&SysMenu{}).Count(&menuCount).Error; err != nil {
		return err
	}
	if menuCount == 0 {
		if err := seedDefaultData(db); err != nil {
			return err
		}
	}
	return nil
}

// ensureDevicePushMenu idempotently adds the "终端与推送" menu for existing databases.
func ensureDevicePushMenu(db *gorm.DB) {
	var count int64
	if err := db.Model(&SysMenu{}).Where("path = ?", "/location/device").Count(&count).Error; err != nil || count > 0 {
		return
	}
	menu := SysMenu{
		ParentID:  2, // 位置业务
		Type:      2,
		Title:     "终端与推送",
		Path:      "/location/device",
		Component: "device/index",
		Icon:      "Bell",
		PermCode:  "device:list",
		Sort:      4,
		Visible:   true,
		Scope:     "all",
	}
	if err := db.Create(&menu).Error; err != nil {
		return
	}
	var roles []SysRole
	if err := db.Where("code = ?", "tenant_admin").Find(&roles).Error; err == nil {
		for _, r := range roles {
			_ = db.Create(&SysRoleMenu{RoleID: r.ID, MenuID: menu.ID}).Error
		}
	}
}

// ensurePatrolMenu idempotently adds the "巡检管理" menu for existing databases.
func ensurePatrolMenu(db *gorm.DB) {
	var count int64
	if err := db.Model(&SysMenu{}).Where("path = ?", "/location/patrol").Count(&count).Error; err != nil || count > 0 {
		return
	}
	menu := SysMenu{
		ParentID:  2, // 位置业务
		Type:      2,
		Title:     "巡检管理",
		Path:      "/location/patrol",
		Component: "patrol/index",
		Icon:      "Aim",
		PermCode:  "patrol:list",
		Sort:      5,
		Visible:   true,
		Scope:     "all",
	}
	if err := db.Create(&menu).Error; err != nil {
		return
	}
	var roles []SysRole
	if err := db.Where("code = ?", "tenant_admin").Find(&roles).Error; err == nil {
		for _, r := range roles {
			_ = db.Create(&SysRoleMenu{RoleID: r.ID, MenuID: menu.ID}).Error
		}
	}
}

func seedDefaultData(db *gorm.DB) error {
	return db.Transaction(func(tx *gorm.DB) error {
		// 1. Default demo tenant
		demoTenant := Tenant{
			Name:       "默认演示企业",
			Code:       "default",
			Status:     1,
			MaxUsers:   100,
			MaxBeacons: 1000,
		}
		if err := tx.Create(&demoTenant).Error; err != nil {
			return err
		}

		// 2. Default menus
		menus := []SysMenu{
			{ID: 1, ParentID: 0, Type: 2, Title: "实时监控", Path: "/dashboard", Component: "dashboard/index", Icon: "Monitor", PermCode: "dashboard:view", Sort: 1, Visible: true, Scope: "all"},
			{ID: 2, ParentID: 0, Type: 1, Title: "位置业务", Path: "/location", Component: "", Icon: "Location", PermCode: "", Sort: 2, Visible: true, Scope: "all"},
			{ID: 3, ParentID: 2, Type: 2, Title: "场地管理", Path: "/location/venue", Component: "venue/index", Icon: "OfficeBuilding", PermCode: "venue:list", Sort: 1, Visible: true, Scope: "all"},
			{ID: 4, ParentID: 2, Type: 2, Title: "信标管理", Path: "/location/beacon", Component: "beacon/index", Icon: "Connection", PermCode: "beacon:list", Sort: 2, Visible: true, Scope: "all"},
			{ID: 5, ParentID: 2, Type: 2, Title: "轨迹回放", Path: "/location/track", Component: "track/index", Icon: "MapLocation", PermCode: "track:list", Sort: 3, Visible: true, Scope: "all"},
			{ID: 6, ParentID: 0, Type: 1, Title: "系统管理", Path: "/system", Component: "", Icon: "Setting", PermCode: "", Sort: 3, Visible: true, Scope: "all"},
			{ID: 7, ParentID: 6, Type: 2, Title: "账号管理", Path: "/system/user", Component: "system/user/index", Icon: "User", PermCode: "sys:user:list", Sort: 1, Visible: true, Scope: "all"},
			{ID: 8, ParentID: 6, Type: 2, Title: "角色管理", Path: "/system/role", Component: "system/role/index", Icon: "UserFilled", PermCode: "sys:role:list", Sort: 2, Visible: true, Scope: "all"},
			{ID: 9, ParentID: 6, Type: 2, Title: "菜单管理", Path: "/system/menu", Component: "system/menu/index", Icon: "Menu", PermCode: "sys:menu:list", Sort: 3, Visible: true, Scope: "platform"},
			{ID: 10, ParentID: 0, Type: 2, Title: "租户管理", Path: "/tenant", Component: "tenant/index", Icon: "Grid", PermCode: "platform:tenant:list", Sort: 4, Visible: true, Scope: "platform"},
			// Button permissions
			{ID: 11, ParentID: 4, Type: 3, Title: "新增信标", PermCode: "beacon:create", Sort: 1, Visible: false, Scope: "all"},
			{ID: 12, ParentID: 4, Type: 3, Title: "编辑信标", PermCode: "beacon:edit", Sort: 2, Visible: false, Scope: "all"},
			{ID: 13, ParentID: 4, Type: 3, Title: "删除信标", PermCode: "beacon:delete", Sort: 3, Visible: false, Scope: "all"},
			{ID: 14, ParentID: 7, Type: 3, Title: "管理账号", PermCode: "sys:user:manage", Sort: 1, Visible: false, Scope: "all"},
			{ID: 15, ParentID: 8, Type: 3, Title: "管理角色", PermCode: "sys:role:manage", Sort: 1, Visible: false, Scope: "all"},
		}
		if err := tx.Create(&menus).Error; err != nil {
			return err
		}

		// 3. Platform Super Admin (tenant_id = 0)
		adminHash, _ := bcrypt.GenerateFromPassword([]byte("admin123"), bcrypt.DefaultCost)
		platformAdmin := SysUser{
			TenantID:     0,
			Username:     "admin",
			PasswordHash: string(adminHash),
			Nickname:     "平台超级管理员",
			Status:       1,
			IsPlatform:   true,
			IsOwner:      true,
		}
		if err := tx.Create(&platformAdmin).Error; err != nil {
			return err
		}

		// 4. Default Tenant Admin Role & User (demo / demo123)
		tenantRole := SysRole{
			TenantID:  demoTenant.ID,
			Name:      "企业管理员",
			Code:      "tenant_admin",
			DataScope: 1,
			Status:    1,
			Remark:    "拥有本租户全部业务及账号权限",
		}
		if err := tx.Create(&tenantRole).Error; err != nil {
			return err
		}
		for _, m := range menus {
			if m.Scope == "platform" {
				continue
			}
			if err := tx.Create(&SysRoleMenu{RoleID: tenantRole.ID, MenuID: m.ID}).Error; err != nil {
				return err
			}
		}

		demoHash, _ := bcrypt.GenerateFromPassword([]byte("demo123"), bcrypt.DefaultCost)
		demoUser := SysUser{
			TenantID:     demoTenant.ID,
			Username:     "demo",
			PasswordHash: string(demoHash),
			Nickname:     "演示租户管理员",
			Status:       1,
			IsPlatform:   false,
			IsOwner:      true,
		}
		if err := tx.Create(&demoUser).Error; err != nil {
			return err
		}
		return tx.Create(&SysUserRole{UserID: demoUser.ID, RoleID: tenantRole.ID}).Error
	})
}
