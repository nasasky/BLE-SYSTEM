package router

import (
	"github.com/gin-gonic/gin"

	"go_backend/internal/config"
	"go_backend/internal/handler/admin"
	"go_backend/internal/middleware"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/fcm"
)

func registerAdminRoutes(v1 *gin.RouterGroup, cfg *config.Config, clients *db.Clients, fcmClient *fcm.Client) {
	authHandler := &admin.AuthHandler{DB: clients.MySQL, RDB: clients.Redis, Cfg: cfg}
	rbacHandler := &admin.RBACHandler{DB: clients.MySQL, RDB: clients.Redis}
	bizHandler := &admin.BusinessHandler{DB: clients.MySQL, Mongo: clients.Mongo, RDB: clients.Redis, FCM: fcmClient}
	patrolHandler := &admin.PatrolHandler{DB: clients.MySQL}

	adminGroup := v1.Group("/admin")
	adminGroup.POST("/auth/login", authHandler.Login)

	adminAuth := adminGroup.Group("")
	adminAuth.Use(middleware.JWTAuth(cfg.JWT.Secret), middleware.RequireClientType("admin"))
	{
		adminAuth.GET("/auth/profile", authHandler.Profile)

		// Menus (Platform Admin writes, all authenticated admins can list scope-filtered menus)
		adminAuth.GET("/menus", rbacHandler.ListMenus)
		adminAuth.POST("/menus", middleware.RequirePlatform(), rbacHandler.CreateMenu)
		adminAuth.PUT("/menus/:id", middleware.RequirePlatform(), rbacHandler.UpdateMenu)
		adminAuth.DELETE("/menus/:id", middleware.RequirePlatform(), rbacHandler.DeleteMenu)

		// Tenants (Platform Admin only)
		adminAuth.GET("/tenants", middleware.RequirePlatform(), rbacHandler.ListTenants)
		adminAuth.POST("/tenants", middleware.RequirePlatform(), rbacHandler.CreateTenant)
		adminAuth.PUT("/tenants/:id", middleware.RequirePlatform(), rbacHandler.UpdateTenant)

		// Roles & Users (Tenant Scoped)
		adminAuth.GET("/roles", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:role:list"), rbacHandler.ListRoles)
		adminAuth.POST("/roles", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:role:manage"), rbacHandler.CreateRole)
		adminAuth.PUT("/roles/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:role:manage"), rbacHandler.UpdateRole)
		adminAuth.DELETE("/roles/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:role:manage"), rbacHandler.DeleteRole)
		adminAuth.GET("/roles/:id/menus", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:role:list"), rbacHandler.GetRoleMenus)
		adminAuth.PUT("/roles/:id/menus", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:role:manage"), rbacHandler.AssignRoleMenus)

		adminAuth.GET("/users", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:user:list"), rbacHandler.ListUsers)
		adminAuth.POST("/users", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:user:manage"), rbacHandler.CreateUser)
		adminAuth.PUT("/users/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:user:manage"), rbacHandler.UpdateUser)
		adminAuth.DELETE("/users/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "sys:user:manage"), rbacHandler.DeleteUser)

		// Venues, Beacons, Tracks, Monitor
		adminAuth.GET("/venues", middleware.RequirePerm(clients.MySQL, clients.Redis, "venue:list"), bizHandler.ListVenues)
		adminAuth.POST("/venues", middleware.RequirePerm(clients.MySQL, clients.Redis, "venue:list"), bizHandler.CreateVenue)
		adminAuth.PUT("/venues/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "venue:list"), bizHandler.UpdateVenue)
		adminAuth.DELETE("/venues/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "venue:list"), bizHandler.DeleteVenue)

		adminAuth.GET("/beacons", middleware.RequirePerm(clients.MySQL, clients.Redis, "beacon:list"), bizHandler.ListBeacons)
		adminAuth.GET("/beacons/reports", middleware.RequirePerm(clients.MySQL, clients.Redis, "beacon:list"), bizHandler.ListBeaconReports)
		adminAuth.POST("/beacons", middleware.RequirePerm(clients.MySQL, clients.Redis, "beacon:create"), bizHandler.CreateBeacon)
		adminAuth.PUT("/beacons/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "beacon:edit"), bizHandler.UpdateBeacon)
		adminAuth.DELETE("/beacons/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "beacon:delete"), bizHandler.DeleteBeacon)

		adminAuth.GET("/tracks", middleware.RequirePerm(clients.MySQL, clients.Redis, "track:list"), bizHandler.ListTracks)
		adminAuth.GET("/monitor/online", middleware.RequirePerm(clients.MySQL, clients.Redis, "dashboard:view"), bizHandler.OnlinePositions)

		adminAuth.GET("/devices", middleware.RequirePerm(clients.MySQL, clients.Redis, "device:list"), bizHandler.ListAppDevices)
		adminAuth.GET("/messages", middleware.RequirePerm(clients.MySQL, clients.Redis, "device:list"), bizHandler.ListMessages)
		adminAuth.POST("/messages/send", middleware.RequirePerm(clients.MySQL, clients.Redis, "device:list"), bizHandler.SendMessage)

		// Patrol points, tasks & check-in logs
		adminAuth.GET("/patrol/points", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.ListPoints)
		adminAuth.POST("/patrol/points", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.CreatePoint)
		adminAuth.DELETE("/patrol/points/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.DeletePoint)
		adminAuth.GET("/patrol/tasks", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.ListTasks)
		adminAuth.POST("/patrol/tasks", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.CreateTask)
		adminAuth.DELETE("/patrol/tasks/:id", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.DeleteTask)
		adminAuth.GET("/patrol/checkins", middleware.RequirePerm(clients.MySQL, clients.Redis, "patrol:list"), patrolHandler.ListCheckins)
	}
}
