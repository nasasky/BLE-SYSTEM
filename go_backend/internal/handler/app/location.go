package app

import (
	"encoding/json"
	"fmt"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/gorm"

	"go_backend/internal/config"
	"go_backend/internal/handler/admin"
	"go_backend/internal/middleware"
	mongomodel "go_backend/internal/model/mongo"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/jwt"
	"go_backend/internal/pkg/response"
)

type LocationHandler struct {
	DB    *gorm.DB
	Mongo *mongo.Database
	RDB   *redis.Client
	Cfg   *config.Config
}

type appLoginReq struct {
	TenantCode string `json:"tenant_code"`
	Username   string `json:"username" binding:"required"`
	Password   string `json:"password" binding:"required"`
}

func (h *LocationHandler) Login(c *gin.Context) {
	var req appLoginReq
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}

	var tenant mysql.Tenant
	var user mysql.SysUser
	if req.TenantCode != "" {
		if err := h.DB.Where("code = ? AND status = 1", req.TenantCode).First(&tenant).Error; err != nil {
			response.Unauthorized(c, "租户不存在或已停用")
			return
		}
		if err := h.DB.Where("tenant_id = ? AND username = ? AND status = 1", tenant.ID, req.Username).First(&user).Error; err != nil {
			response.Unauthorized(c, "账号或密码错误")
			return
		}
	} else {
		// Resolve tenant directly from account username (exclude platform-only users).
		if err := h.DB.Where("username = ? AND tenant_id > 0 AND status = 1", req.Username).Order("id ASC").First(&user).Error; err != nil {
			response.Unauthorized(c, "账号或密码错误")
			return
		}
		if err := h.DB.Where("id = ? AND status = 1", user.TenantID).First(&tenant).Error; err != nil {
			response.Forbidden(c, "所属租户不存在或已停用")
			return
		}
	}
	if err := bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(req.Password)); err != nil {
		response.Unauthorized(c, "账号或密码错误")
		return
	}

	token, err := jwt.GenerateToken(h.Cfg.JWT.Secret, h.Cfg.JWT.ExpireHours, jwt.Claims{
		UserID:     user.ID,
		TenantID:   user.TenantID,
		Username:   user.Username,
		ClientType: "app",
	})
	if err != nil {
		response.InternalError(c, "token generation failed")
		return
	}
	response.OK(c, gin.H{
		"token":  token,
		"user":   user,
		"tenant": tenant,
	})
}

// GetBeacons returns active beacons for the user's tenant in Flutter Beacon JSON format.
func (h *LocationHandler) GetBeacons(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	cacheKey := admin.BeaconCacheKey(tenantID)
	if cached, err := h.RDB.Get(c.Request.Context(), cacheKey).Result(); err == nil {
		var list []gin.H
		if json.Unmarshal([]byte(cached), &list) == nil {
			response.OK(c, list)
			return
		}
	}

	var beacons []mysql.Beacon
	if err := h.DB.Where("tenant_id = ? AND status = 1", tenantID).Find(&beacons).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	out := make([]gin.H, 0, len(beacons))
	for _, b := range beacons {
		out = append(out, gin.H{
			"id":             b.DeviceID,
			"name":           b.Name,
			"advertisedName": b.AdvertisedName,
			"latitude":       b.Latitude,
			"longitude":      b.Longitude,
			"txPower":        b.TxPower,
		})
	}
	if data, err := json.Marshal(out); err == nil {
		_ = h.RDB.Set(c.Request.Context(), cacheKey, data, 10*time.Minute).Err()
	}
	response.OK(c, out)
}

type uploadPoint struct {
	Source         string    `json:"source" binding:"required"`
	Latitude       float64   `json:"latitude" binding:"required"`
	Longitude      float64   `json:"longitude" binding:"required"`
	AccuracyMeters float64   `json:"accuracy_meters"`
	Confidence     float64   `json:"confidence"`
	BeaconCount    int       `json:"beacon_count"`
	RecordedAt     time.Time `json:"recorded_at"`
}

func (h *LocationHandler) BatchUploadLocations(c *gin.Context) {
	var req struct {
		Points []uploadPoint `json:"points" binding:"required,min=1"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}

	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	now := time.Now()

	docs := make([]any, 0, len(req.Points))
	var latest uploadPoint
	for _, p := range req.Points {
		recAt := p.RecordedAt
		if recAt.IsZero() {
			recAt = now
		}
		p.RecordedAt = recAt
		docs = append(docs, mongomodel.PositionTrack{
			TenantID:       tenantID,
			UserID:         userID,
			Source:         p.Source,
			Latitude:       p.Latitude,
			Longitude:      p.Longitude,
			AccuracyMeters: p.AccuracyMeters,
			Confidence:     p.Confidence,
			BeaconCount:    p.BeaconCount,
			RecordedAt:     recAt,
			CreatedAt:      now,
		})
		if latest.RecordedAt.IsZero() || recAt.After(latest.RecordedAt) {
			latest = p
		}
	}

	if _, err := h.Mongo.Collection("position_tracks").InsertMany(c.Request.Context(), docs); err != nil {
		response.InternalError(c, err.Error())
		return
	}

	latestKey := fmt.Sprintf("t:%d:pos:latest:%d", tenantID, userID)
	_ = h.RDB.HSet(c.Request.Context(), latestKey, map[string]any{
		"user_id":     userID,
		"source":      latest.Source,
		"latitude":    latest.Latitude,
		"longitude":   latest.Longitude,
		"accuracy":    latest.AccuracyMeters,
		"recorded_at": latest.RecordedAt.Format(time.RFC3339),
	}).Err()
	_ = h.RDB.Expire(c.Request.Context(), latestKey, 5*time.Minute).Err()

	response.OK(c, gin.H{"inserted": len(docs)})
}

func (h *LocationHandler) MyTracks(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	opts := options.Find().SetSort(bson.D{{Key: "recorded_at", Value: -1}}).SetLimit(200)
	cur, err := h.Mongo.Collection("position_tracks").Find(c.Request.Context(), bson.M{
		"tenant_id": tenantID,
		"user_id":   userID,
	}, opts)
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	defer cur.Close(c.Request.Context())

	var list []mongomodel.PositionTrack
	if err := cur.All(c.Request.Context(), &list); err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, list)
}
