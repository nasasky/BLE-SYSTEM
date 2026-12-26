package router

import (
	"github.com/gin-gonic/gin"

	"go_backend/internal/config"
	"go_backend/internal/handler/app"
	"go_backend/internal/middleware"
	"go_backend/internal/pkg/db"
)

func registerAppRoutes(v1 *gin.RouterGroup, cfg *config.Config, clients *db.Clients) {
	appHandler := &app.LocationHandler{DB: clients.MySQL, Mongo: clients.Mongo, RDB: clients.Redis, Cfg: cfg}

	appGroup := v1.Group("/app")
	appGroup.POST("/auth/login", appHandler.Login)

	appAuth := appGroup.Group("")
	appAuth.Use(middleware.JWTAuth(cfg.JWT.Secret), middleware.RequireClientType("app"))
	{
		appAuth.GET("/venues", appHandler.GetVenues)
		appAuth.GET("/beacons", appHandler.GetBeacons)
		appAuth.POST("/beacons", appHandler.BindBeacon)
		appAuth.POST("/beacons/observe", appHandler.ReportBeaconObservations)
		appAuth.DELETE("/beacons/:device_id", appHandler.UnbindBeacon)
		appAuth.POST("/device/sync", appHandler.SyncDevice)
		appAuth.GET("/messages", appHandler.ListMessages)
		appAuth.POST("/messages/:id/read", appHandler.MarkMessageRead)
		appAuth.POST("/locations/batch", appHandler.BatchUploadLocations)
		appAuth.GET("/tracks", appHandler.MyTracks)
	}
}
