package admin

import (
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/gorm"

	"go_backend/internal/middleware"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/response"
)

type RBACHandler struct {
	DB  *gorm.DB
	RDB *redis.Client
}

// --- Menus (Platform Admin) ---

func (h *RBACHandler) ListMenus(c *gin.Context) {
	var menus []mysql.SysMenu
	q := h.DB.Order("sort ASC, id ASC")
	if !middleware.IsPlatform(c) {
		q = q.Where("scope <> 'platform'")
	}
	if err := q.Find(&menus).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, middleware.BuildMenuTree(menus))
}

func (h *RBACHandler) CreateMenu(c *gin.Context) {
	var req mysql.SysMenu
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	if err := h.DB.Create(&req).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, req)
}

func (h *RBACHandler) UpdateMenu(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req mysql.SysMenu
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	req.ID = id
	if err := h.DB.Model(&mysql.SysMenu{}).Where("id = ?", id).Updates(map[string]any{
		"parent_id": req.ParentID,
		"type":      req.Type,
		"title":     req.Title,
		"path":      req.Path,
		"component": req.Component,
		"icon":      req.Icon,
		"perm_code": req.PermCode,
		"sort":      req.Sort,
		"visible":   req.Visible,
		"scope":     req.Scope,
	}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, req)
}

func (h *RBACHandler) DeleteMenu(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	_ = h.DB.Where("menu_id = ?", id).Delete(&mysql.SysRoleMenu{}).Error
	if err := h.DB.Delete(&mysql.SysMenu{}, id).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, nil)
}

// --- Roles (Tenant Scoped) ---

func (h *RBACHandler) ListRoles(c *gin.Context) {
	var roles []mysql.SysRole
	if err := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c))).Order("id ASC").Find(&roles).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, roles)
}

func (h *RBACHandler) CreateRole(c *gin.Context) {
	var req mysql.SysRole
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	req.TenantID = middleware.GetTenantID(c)
	if err := h.DB.Create(&req).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, req)
}

func (h *RBACHandler) UpdateRole(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req mysql.SysRole
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	if err := h.DB.Model(&mysql.SysRole{}).Where("id = ? AND tenant_id = ?", id, tenantID).Updates(map[string]any{
		"name":       req.Name,
		"code":       req.Code,
		"data_scope": req.DataScope,
		"status":     req.Status,
		"remark":     req.Remark,
	}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	middleware.InvalidateTenantPermCache(c.Request.Context(), h.RDB, tenantID)
	response.OK(c, nil)
}

func (h *RBACHandler) DeleteRole(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	tenantID := middleware.GetTenantID(c)
	res := h.DB.Where("id = ? AND tenant_id = ?", id, tenantID).Delete(&mysql.SysRole{})
	if res.Error != nil {
		response.InternalError(c, res.Error.Error())
		return
	}
	if res.RowsAffected > 0 {
		_ = h.DB.Where("role_id = ?", id).Delete(&mysql.SysRoleMenu{}).Error
		_ = h.DB.Where("role_id = ?", id).Delete(&mysql.SysUserRole{}).Error
		middleware.InvalidateTenantPermCache(c.Request.Context(), h.RDB, tenantID)
	}
	response.OK(c, nil)
}

func (h *RBACHandler) GetRoleMenus(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var role mysql.SysRole
	if err := h.DB.Where("id = ? AND tenant_id = ?", id, middleware.GetTenantID(c)).First(&role).Error; err != nil {
		response.BadRequest(c, "role not found")
		return
	}
	var menuIDs []uint64
	_ = h.DB.Model(&mysql.SysRoleMenu{}).Where("role_id = ?", id).Pluck("menu_id", &menuIDs).Error
	response.OK(c, menuIDs)
}

func (h *RBACHandler) AssignRoleMenus(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req struct {
		MenuIDs []uint64 `json:"menu_ids"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	var role mysql.SysRole
	if err := h.DB.Where("id = ? AND tenant_id = ?", id, tenantID).First(&role).Error; err != nil {
		response.BadRequest(c, "role not found")
		return
	}

	err = h.DB.Transaction(func(tx *gorm.DB) error {
		if err := tx.Where("role_id = ?", id).Delete(&mysql.SysRoleMenu{}).Error; err != nil {
			return err
		}
		for _, mid := range req.MenuIDs {
			if err := tx.Create(&mysql.SysRoleMenu{RoleID: id, MenuID: mid}).Error; err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	middleware.InvalidateTenantPermCache(c.Request.Context(), h.RDB, tenantID)
	response.OK(c, nil)
}

// --- Users / Accounts (Tenant Scoped) ---

func (h *RBACHandler) ListUsers(c *gin.Context) {
	var users []mysql.SysUser
	if err := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c))).Preload("Roles").Order("id ASC").Find(&users).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, users)
}

func (h *RBACHandler) CreateUser(c *gin.Context) {
	var req struct {
		Username string   `json:"username" binding:"required"`
		Password string   `json:"password" binding:"required"`
		Nickname string   `json:"nickname"`
		Phone    string   `json:"phone"`
		Email    string   `json:"email"`
		Status   int8     `json:"status"`
		RoleIDs  []uint64 `json:"role_ids"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	if req.Status == 0 {
		req.Status = 1
	}
	user := mysql.SysUser{
		TenantID:     tenantID,
		Username:     req.Username,
		PasswordHash: string(hash),
		Nickname:     req.Nickname,
		Phone:        req.Phone,
		Email:        req.Email,
		Status:       req.Status,
	}
	err = h.DB.Transaction(func(tx *gorm.DB) error {
		if err := tx.Create(&user).Error; err != nil {
			return err
		}
		for _, rid := range req.RoleIDs {
			if err := tx.Create(&mysql.SysUserRole{UserID: user.ID, RoleID: rid}).Error; err != nil {
				return err
			}
		}
		return nil
	})
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, user)
}

func (h *RBACHandler) UpdateUser(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req struct {
		Nickname string   `json:"nickname"`
		Phone    string   `json:"phone"`
		Email    string   `json:"email"`
		Status   int8     `json:"status"`
		Password string   `json:"password"`
		RoleIDs  []uint64 `json:"role_ids"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	updates := map[string]any{
		"nickname": req.Nickname,
		"phone":    req.Phone,
		"email":    req.Email,
		"status":   req.Status,
	}
	if req.Password != "" {
		hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
		if err != nil {
			response.InternalError(c, err.Error())
			return
		}
		updates["password_hash"] = string(hash)
	}

	err = h.DB.Transaction(func(tx *gorm.DB) error {
		res := tx.Model(&mysql.SysUser{}).Where("id = ? AND tenant_id = ?", id, tenantID).Updates(updates)
		if res.Error != nil {
			return res.Error
		}
		if res.RowsAffected == 0 {
			return gorm.ErrRecordNotFound
		}
		if req.RoleIDs != nil {
			if err := tx.Where("user_id = ?", id).Delete(&mysql.SysUserRole{}).Error; err != nil {
				return err
			}
			for _, rid := range req.RoleIDs {
				if err := tx.Create(&mysql.SysUserRole{UserID: id, RoleID: rid}).Error; err != nil {
					return err
				}
			}
		}
		return nil
	})
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	_ = h.RDB.Del(c.Request.Context(), middleware.PermCacheKey(tenantID, id)).Err()
	response.OK(c, nil)
}

func (h *RBACHandler) DeleteUser(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	tenantID := middleware.GetTenantID(c)
	res := h.DB.Where("id = ? AND tenant_id = ? AND is_owner = ?", id, tenantID, false).Delete(&mysql.SysUser{})
	if res.Error != nil {
		response.InternalError(c, res.Error.Error())
		return
	}
	if res.RowsAffected > 0 {
		_ = h.DB.Where("user_id = ?", id).Delete(&mysql.SysUserRole{}).Error
		_ = h.RDB.Del(c.Request.Context(), middleware.PermCacheKey(tenantID, id)).Err()
	}
	response.OK(c, nil)
}

// --- Tenants (Platform Admin Only) ---

func (h *RBACHandler) ListTenants(c *gin.Context) {
	var tenants []mysql.Tenant
	if err := h.DB.Order("id DESC").Find(&tenants).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, tenants)
}

func (h *RBACHandler) CreateTenant(c *gin.Context) {
	var req struct {
		Name          string     `json:"name" binding:"required"`
		Code          string     `json:"code" binding:"required"`
		MaxUsers      int        `json:"max_users"`
		MaxBeacons    int        `json:"max_beacons"`
		ExpireAt      *time.Time `json:"expire_at"`
		AdminUsername string     `json:"admin_username" binding:"required"`
		AdminPassword string     `json:"admin_password" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	if req.MaxUsers == 0 {
		req.MaxUsers = 50
	}
	if req.MaxBeacons == 0 {
		req.MaxBeacons = 500
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.AdminPassword), bcrypt.DefaultCost)
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}

	tenant := mysql.Tenant{
		Name:       req.Name,
		Code:       req.Code,
		Status:     1,
		MaxUsers:   req.MaxUsers,
		MaxBeacons: req.MaxBeacons,
		ExpireAt:   req.ExpireAt,
	}

	err = h.DB.Transaction(func(tx *gorm.DB) error {
		if err := tx.Create(&tenant).Error; err != nil {
			return err
		}
		role := mysql.SysRole{
			TenantID:  tenant.ID,
			Name:      "企业管理员",
			Code:      "tenant_admin",
			DataScope: 1,
			Status:    1,
		}
		if err := tx.Create(&role).Error; err != nil {
			return err
		}
		var menus []mysql.SysMenu
		if err := tx.Where("scope <> 'platform'").Find(&menus).Error; err != nil {
			return err
		}
		for _, m := range menus {
			if err := tx.Create(&mysql.SysRoleMenu{RoleID: role.ID, MenuID: m.ID}).Error; err != nil {
				return err
			}
		}
		owner := mysql.SysUser{
			TenantID:     tenant.ID,
			Username:     req.AdminUsername,
			PasswordHash: string(hash),
			Nickname:     req.Name + "管理员",
			Status:       1,
			IsOwner:      true,
		}
		if err := tx.Create(&owner).Error; err != nil {
			return err
		}
		return tx.Create(&mysql.SysUserRole{UserID: owner.ID, RoleID: role.ID}).Error
	})
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, tenant)
}

func (h *RBACHandler) UpdateTenant(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req mysql.Tenant
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	if err := h.DB.Model(&mysql.Tenant{}).Where("id = ?", id).Updates(map[string]any{
		"name":        req.Name,
		"status":      req.Status,
		"max_users":   req.MaxUsers,
		"max_beacons": req.MaxBeacons,
		"expire_at":   req.ExpireAt,
	}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, nil)
}
