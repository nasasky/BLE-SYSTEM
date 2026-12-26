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

func (h *LocationHandler) GetVenues(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	var venues []mysql.Venue
	if err := h.DB.Where("tenant_id = ? AND status = 1", tenantID).Order("id ASC").Find(&venues).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, venues)
}

type bindBeaconReq struct {
	DeviceID       string  `json:"device_id" binding:"required"`
	Name           string  `json:"name" binding:"required"`
	AdvertisedName string  `json:"advertised_name"`
	VenueID        uint64  `json:"venue_id"`
	FloorID        uint64  `json:"floor_id"`
	Latitude       float64 `json:"latitude"`
	Longitude      float64 `json:"longitude"`
	TxPower        int     `json:"tx_power"`
}

func (h *LocationHandler) BindBeacon(c *gin.Context) {
	var req bindBeaconReq
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	if req.TxPower == 0 {
		req.TxPower = -59
	}

	var existing mysql.Beacon
	err := h.DB.Where("tenant_id = ? AND LOWER(device_id) = LOWER(?)", tenantID, req.DeviceID).First(&existing).Error
	if err == nil {
		existing.Name = req.Name
		existing.AdvertisedName = req.AdvertisedName
		existing.VenueID = req.VenueID
		existing.FloorID = req.FloorID
		existing.Latitude = req.Latitude
		existing.Longitude = req.Longitude
		existing.TxPower = req.TxPower
		existing.Status = 1
		if err := h.DB.Save(&existing).Error; err != nil {
			response.InternalError(c, err.Error())
			return
		}
		_ = h.RDB.Del(c.Request.Context(), admin.BeaconCacheKey(tenantID)).Err()
		response.OK(c, existing)
		return
	}

	b := mysql.Beacon{
		TenantID:       tenantID,
		VenueID:        req.VenueID,
		FloorID:        req.FloorID,
		DeviceID:       req.DeviceID,
		Name:           req.Name,
		AdvertisedName: req.AdvertisedName,
		Latitude:       req.Latitude,
		Longitude:      req.Longitude,
		TxPower:        req.TxPower,
		Status:         1,
	}
	if err := h.DB.Create(&b).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	_ = h.RDB.Del(c.Request.Context(), admin.BeaconCacheKey(tenantID)).Err()
	response.OK(c, b)
}

func (h *LocationHandler) UnbindBeacon(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	deviceID := c.Param("device_id")
	if deviceID == "" {
		response.BadRequest(c, "device_id is required")
		return
	}
	res := h.DB.Where("tenant_id = ? AND LOWER(device_id) = LOWER(?)", tenantID, deviceID).Delete(&mysql.Beacon{})
	if res.Error != nil {
		response.InternalError(c, res.Error.Error())
		return
	}
	_ = h.RDB.Del(c.Request.Context(), admin.BeaconCacheKey(tenantID)).Err()
	response.OK(c, gin.H{"deleted": res.RowsAffected})
}

type beaconObservation struct {
	DeviceID     string   `json:"device_id" binding:"required"`
	RSSI         int      `json:"rssi"`
	Latitude     float64  `json:"latitude"`
	Longitude    float64  `json:"longitude"`
	Accuracy     float64  `json:"accuracy"`
	BatteryMv    int      `json:"battery_mv"`
	TemperatureC *float64 `json:"temperature_c"`
}

// ReportBeaconObservations updates latest observation snapshots without modifying
// the registered calibration coordinates of beacons.
func (h *LocationHandler) ReportBeaconObservations(c *gin.Context) {
	var req struct {
		Items []beaconObservation `json:"items" binding:"required,min=1"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	clientIP := c.ClientIP()
	now := time.Now()

	updated := 0
	for _, it := range req.Items {
		updates := map[string]any{
			"last_seen_at": now,
			"last_seen_by": userID,
			"last_rssi":    it.RSSI,
			"last_seen_ip": clientIP,
		}
		if it.Latitude != 0 && it.Longitude != 0 {
			updates["last_seen_lat"] = it.Latitude
			updates["last_seen_lng"] = it.Longitude
			updates["last_seen_acc"] = it.Accuracy
		}
		if it.BatteryMv > 0 {
			updates["battery_mv"] = it.BatteryMv
		}
		if it.TemperatureC != nil {
			updates["temperature_c"] = *it.TemperatureC
		}
		res := h.DB.Model(&mysql.Beacon{}).
			Where("tenant_id = ? AND LOWER(device_id) = LOWER(?)", tenantID, it.DeviceID).
			Updates(updates)
		if res.Error == nil && res.RowsAffected > 0 {
			updated += int(res.RowsAffected)
		}
	}
	response.OK(c, gin.H{"updated": updated})
}

// --- Device Sync & In-App Push Messages ---

type syncDeviceReq struct {
	DeviceKey  string `json:"device_key" binding:"required"`
	Platform   string `json:"platform"`
	Model      string `json:"model"`
	OSVersion  string `json:"os_version"`
	AppVersion string `json:"app_version"`
	PushToken  string `json:"push_token"`
}

func (h *LocationHandler) SyncDevice(c *gin.Context) {
	var req syncDeviceReq
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	now := time.Now()

	var dev mysql.AppDevice
	err := h.DB.Where("tenant_id = ? AND device_key = ?", tenantID, req.DeviceKey).First(&dev).Error
	if err == nil {
		dev.UserID = userID
		dev.Platform = req.Platform
		dev.Model = req.Model
		dev.OSVersion = req.OSVersion
		dev.AppVersion = req.AppVersion
		if req.PushToken != "" {
			dev.PushToken = req.PushToken
		}
		dev.LastSeenAt = now
		if err := h.DB.Save(&dev).Error; err != nil {
			response.InternalError(c, err.Error())
			return
		}
		response.OK(c, dev)
		return
	}

	dev = mysql.AppDevice{
		TenantID:   tenantID,
		UserID:     userID,
		DeviceKey:  req.DeviceKey,
		Platform:   req.Platform,
		Model:      req.Model,
		OSVersion:  req.OSVersion,
		AppVersion: req.AppVersion,
		PushToken:  req.PushToken,
		LastSeenAt: now,
	}
	if err := h.DB.Create(&dev).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, dev)
}

func (h *LocationHandler) ListMessages(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	var list []mysql.AppMessage
	if err := h.DB.Where("tenant_id = ? AND (user_id = ? OR user_id = 0)", tenantID, userID).
		Order("id DESC").Limit(100).Find(&list).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	unread := 0
	for _, m := range list {
		if !m.IsRead {
			unread++
		}
	}
	response.OK(c, gin.H{"list": list, "unread_count": unread})
}

func (h *LocationHandler) MarkMessageRead(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	userID := middleware.GetUserID(c)
	id := c.Param("id")
	if err := h.DB.Model(&mysql.AppMessage{}).
		Where("id = ? AND tenant_id = ? AND (user_id = ? OR user_id = 0)", id, tenantID, userID).
		Update("is_read", true).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, nil)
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
