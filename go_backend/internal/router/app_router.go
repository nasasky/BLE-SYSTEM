package router

import (
	"github.com/gin-gonic/gin"

	"go_backend/internal/config"
	"go_backend/internal/handler/app"
	"go_backend/internal/middleware"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/fcm"
)

func registerAppRoutes(v1 *gin.RouterGroup, cfg *config.Config, clients *db.Clients, fcmClient *fcm.Client) {
	appHandler := &app.LocationHandler{DB: clients.MySQL, Mongo: clients.Mongo, RDB: clients.Redis, Cfg: cfg, FCM: fcmClient}

	appGroup := v1.Group("/app")
	appGroup.POST("/auth/login", appHandler.Login)

	appAuth := appGroup.Group("")
	appAuth.Use(middleware.JWTAuth(cfg.JWT.Secret), middleware.RequireClientType("app"))
	{
		appAuth.GET("/venues", appHandler.GetVenues)
		appAuth.GET("/beacons", appHandler.GetBeacons)
		appAuth.POST("/beacons", appHandler.BindBeacon)
		appAuth.POST("/beacons/observe", appHandler.ReportBeaconObservations)
		appAuth.POST("/patrol/checkin", appHandler.AutoCheckin)
		appAuth.DELETE("/beacons/:device_id", appHandler.UnbindBeacon)
		appAuth.POST("/device/sync", appHandler.SyncDevice)
		appAuth.GET("/messages", appHandler.ListMessages)
		appAuth.POST("/messages/:id/read", appHandler.MarkMessageRead)
		appAuth.POST("/locations/batch", appHandler.BatchUploadLocations)
		appAuth.GET("/tracks", appHandler.MyTracks)
	}
}
