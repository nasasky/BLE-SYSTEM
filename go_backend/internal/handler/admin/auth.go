package admin

import (
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/gorm"

	"go_backend/internal/config"
	"go_backend/internal/middleware"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/jwt"
	"go_backend/internal/pkg/response"
)

type AuthHandler struct {
	DB  *gorm.DB
	RDB *redis.Client
	Cfg *config.Config
}

type loginReq struct {
	TenantCode string `json:"tenant_code"`
	Username   string `json:"username" binding:"required"`
	Password   string `json:"password" binding:"required"`
}

func (h *AuthHandler) Login(c *gin.Context) {
	var req loginReq
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}

	var tenantID uint64
	if req.TenantCode != "" && req.TenantCode != "platform" {
		var tenant mysql.Tenant
		if err := h.DB.Where("code = ?", req.TenantCode).First(&tenant).Error; err != nil {
			response.Unauthorized(c, "租户不存在")
			return
		}
		if tenant.Status != 1 {
			response.Forbidden(c, "该租户已被禁用")
			return
		}
		if tenant.ExpireAt != nil && tenant.ExpireAt.Before(time.Now()) {
			response.Forbidden(c, "该租户已过期")
			return
		}
		tenantID = tenant.ID
	}

	var user mysql.SysUser
	if err := h.DB.Where("tenant_id = ? AND username = ?", tenantID, req.Username).First(&user).Error; err != nil {
		response.Unauthorized(c, "账号或密码错误")
		return
	}
	if user.Status != 1 {
		response.Forbidden(c, "账号已被禁用")
		return
	}
	if err := bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(req.Password)); err != nil {
		response.Unauthorized(c, "账号或密码错误")
		return
	}

	token, err := jwt.GenerateToken(h.Cfg.JWT.Secret, h.Cfg.JWT.ExpireHours, jwt.Claims{
		UserID:     user.ID,
		TenantID:   user.TenantID,
		Username:   user.Username,
		IsPlatform: user.IsPlatform,
		ClientType: "admin",
	})
	if err != nil {
		response.InternalError(c, "生成令牌失败")
		return
	}
	response.OK(c, gin.H{"token": token})
}

func (h *AuthHandler) Profile(c *gin.Context) {
	userID := middleware.GetUserID(c)
	tenantID := middleware.GetTenantID(c)
	isPlatform := middleware.IsPlatform(c)

	var user mysql.SysUser
	if err := h.DB.Preload("Roles").First(&user, userID).Error; err != nil {
		response.Unauthorized(c, "用户不存在")
		return
	}

	var tenant *mysql.Tenant
	if tenantID > 0 {
		var t mysql.Tenant
		if err := h.DB.First(&t, tenantID).Error; err == nil {
			tenant = &t
		}
	}

	var menus []mysql.SysMenu
	var perms []string
	if isPlatform {
		_ = h.DB.Where("type IN ? AND visible = ?", []int8{1, 2}, true).
			Order("sort ASC, id ASC").Find(&menus).Error
		_ = h.DB.Model(&mysql.SysMenu{}).Where("perm_code <> ''").Pluck("perm_code", &perms).Error
	} else {
		_ = h.DB.Table("sys_menus m").
			Distinct("m.*").
			Joins("JOIN sys_role_menus rm ON rm.menu_id = m.id").
			Joins("JOIN sys_user_roles ur ON ur.role_id = rm.role_id").
			Joins("JOIN sys_roles r ON r.id = ur.role_id").
			Where("ur.user_id = ? AND r.tenant_id = ? AND r.status = 1 AND m.type IN ? AND m.visible = ? AND m.scope <> 'platform'",
				userID, tenantID, []int8{1, 2}, true).
			Order("m.sort ASC, m.id ASC").
			Find(&menus).Error
		perms, _ = middleware.LoadUserPermissions(c.Request.Context(), h.DB, h.RDB, tenantID, userID)
	}

	response.OK(c, gin.H{
		"user":        user,
		"tenant":      tenant,
		"menus":       middleware.BuildMenuTree(menus),
		"permissions": perms,
	})
}
