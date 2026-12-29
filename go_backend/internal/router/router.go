package router

import (
	"github.com/gin-gonic/gin"

	"go_backend/internal/config"
	"go_backend/internal/middleware"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/fcm"
	"go_backend/internal/pkg/response"
)

func Setup(cfg *config.Config, clients *db.Clients, fcmClient *fcm.Client) *gin.Engine {
	if cfg.Server.Mode != "" {
		gin.SetMode(cfg.Server.Mode)
	}
	r := gin.New()
	r.Use(gin.Logger(), gin.Recovery(), middleware.CORS())

	r.GET("/health", func(c *gin.Context) {
		response.OK(c, gin.H{"status": "up"})
	})

	v1 := r.Group("/api/v1")
	registerAdminRoutes(v1, cfg, clients, fcmClient)
	registerAppRoutes(v1, cfg, clients, fcmClient)

	return r
}
