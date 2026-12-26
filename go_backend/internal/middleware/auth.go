package middleware

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
	"gorm.io/gorm"

	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/jwt"
	"go_backend/internal/pkg/response"
)

const (
	CtxUserID     = "user_id"
	CtxTenantID   = "tenant_id"
	CtxIsPlatform = "is_platform"
	CtxClientType = "client_type"
)

func CORS() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Origin, Content-Type, Authorization, X-Requested-With")
		if c.Request.Method == http.MethodOptions {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	}
}

func JWTAuth(secret string) gin.HandlerFunc {
	return func(c *gin.Context) {
		auth := c.GetHeader("Authorization")
		if !strings.HasPrefix(auth, "Bearer ") {
			response.Unauthorized(c, "missing or invalid authorization header")
			c.Abort()
			return
		}
		claims, err := jwt.ParseToken(secret, strings.TrimPrefix(auth, "Bearer "))
		if err != nil {
			response.Unauthorized(c, "invalid or expired token")
			c.Abort()
			return
		}
		c.Set(CtxUserID, claims.UserID)
		c.Set(CtxTenantID, claims.TenantID)
		c.Set(CtxIsPlatform, claims.IsPlatform)
		c.Set(CtxClientType, claims.ClientType)
		c.Next()
	}
}

func GetUserID(c *gin.Context) uint64   { return c.GetUint64(CtxUserID) }
func GetTenantID(c *gin.Context) uint64 { return c.GetUint64(CtxTenantID) }
func IsPlatform(c *gin.Context) bool    { return c.GetBool(CtxIsPlatform) }
func GetClientType(c *gin.Context) string {
	return c.GetString(CtxClientType)
}

// RequireClientType ensures an App token cannot access Admin routes and vice versa.
func RequireClientType(expected string) gin.HandlerFunc {
	return func(c *gin.Context) {
		if GetClientType(c) != expected {
			response.Forbidden(c, "invalid client token type")
			c.Abort()
			return
		}
		c.Next()
	}
}

func RequirePlatform() gin.HandlerFunc {
	return func(c *gin.Context) {
		if !IsPlatform(c) {
			response.Forbidden(c, "platform administrator required")
			c.Abort()
			return
		}
		c.Next()
	}
}

func PermCacheKey(tenantID, userID uint64) string {
	return fmt.Sprintf("t:%d:perm:u:%d", tenantID, userID)
}

func InvalidateTenantPermCache(ctx context.Context, rdb *redis.Client, tenantID uint64) {
	pattern := fmt.Sprintf("t:%d:perm:u:*", tenantID)
	iter := rdb.Scan(ctx, 0, pattern, 100).Iterator()
	for iter.Next(ctx) {
		_ = rdb.Del(ctx, iter.Val()).Err()
	}
}

func RequirePerm(mysqlDB *gorm.DB, rdb *redis.Client, perm string) gin.HandlerFunc {
	return func(c *gin.Context) {
		if IsPlatform(c) {
			c.Next()
			return
		}
		tenantID := GetTenantID(c)
		userID := GetUserID(c)
		perms, err := LoadUserPermissions(c.Request.Context(), mysqlDB, rdb, tenantID, userID)
		if err != nil {
			response.InternalError(c, "failed to verify permissions")
			c.Abort()
			return
		}
		for _, p := range perms {
			if p == perm {
				c.Next()
				return
			}
		}
		response.Forbidden(c, "permission denied: "+perm)
		c.Abort()
	}
}

func LoadUserPermissions(ctx context.Context, mysqlDB *gorm.DB, rdb *redis.Client, tenantID, userID uint64) ([]string, error) {
	key := PermCacheKey(tenantID, userID)
	if cached, err := rdb.Get(ctx, key).Result(); err == nil {
		var perms []string
		if json.Unmarshal([]byte(cached), &perms) == nil {
			return perms, nil
		}
	}

	var perms []string
	err := mysqlDB.WithContext(ctx).
		Table("sys_menus m").
		Distinct("m.perm_code").
		Joins("JOIN sys_role_menus rm ON rm.menu_id = m.id").
		Joins("JOIN sys_user_roles ur ON ur.role_id = rm.role_id").
		Joins("JOIN sys_roles r ON r.id = ur.role_id").
		Where("ur.user_id = ? AND r.tenant_id = ? AND r.status = 1 AND m.perm_code <> ''", userID, tenantID).
		Pluck("m.perm_code", &perms).Error
	if err != nil {
		return nil, err
	}
	if data, err := json.Marshal(perms); err == nil {
		_ = rdb.Set(ctx, key, data, 15*time.Minute).Err()
	}
	return perms, nil
}

// BuildMenuTree converts a flat list of menus into a nested tree.
func BuildMenuTree(flat []mysql.SysMenu) []*mysql.SysMenu {
	nodes := make(map[uint64]*mysql.SysMenu, len(flat))
	var roots []*mysql.SysMenu
	for i := range flat {
		m := flat[i]
		m.Children = nil
		nodes[m.ID] = &m
	}
	for i := range flat {
		node := nodes[flat[i].ID]
		if node.ParentID == 0 {
			roots = append(roots, node)
			continue
		}
		if parent, ok := nodes[node.ParentID]; ok {
			parent.Children = append(parent.Children, node)
		} else {
			roots = append(roots, node)
		}
	}
	return roots
}
