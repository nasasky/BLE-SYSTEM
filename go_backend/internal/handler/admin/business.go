package admin

import (
	"encoding/json"
	"fmt"
	"log"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/redis/go-redis/v9"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
	"gorm.io/gorm"

	"go_backend/internal/middleware"
	mongomodel "go_backend/internal/model/mongo"
	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/db"
	"go_backend/internal/pkg/fcm"
	"go_backend/internal/pkg/response"
)

type BusinessHandler struct {
	DB    *gorm.DB
	Mongo *mongo.Database
	RDB   *redis.Client
	FCM   *fcm.Client
}

func BeaconCacheKey(tenantID uint64) string {
	return fmt.Sprintf("t:%d:beacons:all", tenantID)
}

func (h *BusinessHandler) ListVenues(c *gin.Context) {
	var venues []mysql.Venue
	if err := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c))).Order("id DESC").Find(&venues).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, venues)
}

func (h *BusinessHandler) CreateVenue(c *gin.Context) {
	var req mysql.Venue
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	req.TenantID = middleware.GetTenantID(c)
	if req.Status == 0 {
		req.Status = 1
	}
	if err := h.DB.Create(&req).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, req)
}

func (h *BusinessHandler) UpdateVenue(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req mysql.Venue
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	if err := h.DB.Model(&mysql.Venue{}).Where("id = ? AND tenant_id = ?", id, middleware.GetTenantID(c)).Updates(map[string]any{
		"name":      req.Name,
		"address":   req.Address,
		"latitude":  req.Latitude,
		"longitude": req.Longitude,
		"status":    req.Status,
	}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, nil)
}

func (h *BusinessHandler) DeleteVenue(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	if err := h.DB.Where("id = ? AND tenant_id = ?", id, middleware.GetTenantID(c)).Delete(&mysql.Venue{}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, nil)
}

// --- Beacons ---

func (h *BusinessHandler) ListBeacons(c *gin.Context) {
	var beacons []mysql.Beacon
	q := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c)))
	if vid := c.Query("venue_id"); vid != "" {
		q = q.Where("venue_id = ?", vid)
	}
	if err := q.Order("id DESC").Find(&beacons).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, beacons)
}

func (h *BusinessHandler) ListBeaconReports(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	filter := bson.M{"tenant_id": tenantID}
	if did := c.Query("device_id"); did != "" {
		filter["device_id"] = bson.M{"$regex": did, "$options": "i"}
	}
	if uidStr := c.Query("user_id"); uidStr != "" {
		if uid, err := strconv.ParseUint(uidStr, 10, 64); err == nil {
			filter["user_id"] = uid
		}
	}
	opts := options.Find().SetSort(bson.D{{Key: "reported_at", Value: -1}}).SetLimit(200)
	cur, err := h.Mongo.Collection("beacon_report_logs").Find(c.Request.Context(), filter, opts)
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	defer cur.Close(c.Request.Context())

	var list []mongomodel.BeaconReportLog
	if err := cur.All(c.Request.Context(), &list); err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, list)
}

func (h *BusinessHandler) CreateBeacon(c *gin.Context) {
	var req mysql.Beacon
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	req.TenantID = tenantID
	if req.TxPower == 0 {
		req.TxPower = -59
	}
	if req.Status == 0 {
		req.Status = 1
	}
	if err := h.DB.Create(&req).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	_ = h.RDB.Del(c.Request.Context(), BeaconCacheKey(tenantID)).Err()
	response.OK(c, req)
}

func (h *BusinessHandler) UpdateBeacon(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	var req mysql.Beacon
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	tenantID := middleware.GetTenantID(c)
	if err := h.DB.Model(&mysql.Beacon{}).Where("id = ? AND tenant_id = ?", id, tenantID).Updates(map[string]any{
		"venue_id":        req.VenueID,
		"floor_id":        req.FloorID,
		"device_id":       req.DeviceID,
		"name":            req.Name,
		"advertised_name": req.AdvertisedName,
		"latitude":        req.Latitude,
		"longitude":       req.Longitude,
		"tx_power":        req.TxPower,
		"status":          req.Status,
	}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	_ = h.RDB.Del(c.Request.Context(), BeaconCacheKey(tenantID)).Err()
	response.OK(c, nil)
}

func (h *BusinessHandler) DeleteBeacon(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 64)
	if err != nil {
		response.BadRequest(c, "invalid id")
		return
	}
	tenantID := middleware.GetTenantID(c)
	if err := h.DB.Where("id = ? AND tenant_id = ?", id, tenantID).Delete(&mysql.Beacon{}).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	_ = h.RDB.Del(c.Request.Context(), BeaconCacheKey(tenantID)).Err()
	response.OK(c, nil)
}

// --- Tracks (MongoDB) & Online Monitor (Redis) ---

func (h *BusinessHandler) ListTracks(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	filter := bson.M{"tenant_id": tenantID}
	if uidStr := c.Query("user_id"); uidStr != "" {
		if uid, err := strconv.ParseUint(uidStr, 10, 64); err == nil {
			filter["user_id"] = uid
		}
	}
	if startStr := c.Query("start"); startStr != "" {
		if start, err := time.Parse(time.RFC3339, startStr); err == nil {
			filter["recorded_at"] = bson.M{"$gte": start}
		}
	}

	opts := options.Find().SetSort(bson.D{{Key: "recorded_at", Value: -1}}).SetLimit(500)
	cur, err := h.Mongo.Collection("position_tracks").Find(c.Request.Context(), filter, opts)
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

func (h *BusinessHandler) OnlinePositions(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	pattern := fmt.Sprintf("t:%d:pos:latest:*", tenantID)
	iter := h.RDB.Scan(c.Request.Context(), 0, pattern, 200).Iterator()
	seen := map[string]bool{}
	var positions []map[string]string
	for iter.Next(c.Request.Context()) {
		vals, err := h.RDB.HGetAll(c.Request.Context(), iter.Val()).Result()
		if err == nil && len(vals) > 0 {
			vals["is_live"] = "true"
			if uid := vals["user_id"]; uid != "" {
				seen[uid] = true
			}
			positions = append(positions, vals)
		}
	}

	// Fallback: include each user's last recorded position from MongoDB when offline.
	pipeline := mongo.Pipeline{
		{{Key: "$match", Value: bson.M{"tenant_id": tenantID}}},
		{{Key: "$sort", Value: bson.D{{Key: "recorded_at", Value: -1}}}},
		{{Key: "$group", Value: bson.D{
			{Key: "_id", Value: "$user_id"},
			{Key: "doc", Value: bson.M{"$first": "$$ROOT"}},
		}}},
		{{Key: "$limit", Value: 100}},
	}
	if cur, err := h.Mongo.Collection("position_tracks").Aggregate(c.Request.Context(), pipeline); err == nil {
		defer cur.Close(c.Request.Context())
		var rows []struct {
			Doc mongomodel.PositionTrack `bson:"doc"`
		}
		if cur.All(c.Request.Context(), &rows) == nil {
			for _, r := range rows {
				uidStr := strconv.FormatUint(r.Doc.UserID, 10)
				if seen[uidStr] {
					continue
				}
				positions = append(positions, map[string]string{
					"user_id":     uidStr,
					"source":      r.Doc.Source,
					"latitude":    strconv.FormatFloat(r.Doc.Latitude, 'f', 6, 64),
					"longitude":   strconv.FormatFloat(r.Doc.Longitude, 'f', 6, 64),
					"accuracy":    strconv.FormatFloat(r.Doc.AccuracyMeters, 'f', 1, 64),
					"recorded_at": r.Doc.RecordedAt.Format(time.RFC3339),
					"is_live":     "false",
				})
			}
		}
	}

	response.OK(c, positions)
}

// --- App Devices & Push Messages ---

type deviceWithUser struct {
	mysql.AppDevice
	Username string `json:"username"`
	Nickname string `json:"nickname"`
}

func (h *BusinessHandler) ListAppDevices(c *gin.Context) {
	tenantID := middleware.GetTenantID(c)
	var rows []deviceWithUser
	err := h.DB.Table("app_devices d").
		Select("d.*, u.username, u.nickname").
		Joins("LEFT JOIN sys_users u ON u.id = d.user_id").
		Where("d.tenant_id = ?", tenantID).
		Order("d.last_seen_at DESC").
		Scan(&rows).Error
	if err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, rows)
}

func (h *BusinessHandler) ListMessages(c *gin.Context) {
	var list []mysql.AppMessage
	if err := h.DB.Scopes(db.TenantScope(middleware.GetTenantID(c))).
		Order("id DESC").Limit(100).Find(&list).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	response.OK(c, list)
}

func (h *BusinessHandler) SendMessage(c *gin.Context) {
	var req struct {
		UserID   uint64 `json:"user_id"` // 0 = broadcast to entire tenant
		DeviceID uint64 `json:"device_id"`
		Title    string `json:"title" binding:"required"`
		Content  string `json:"content" binding:"required"`
		MsgType  string `json:"msg_type"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		response.BadRequest(c, err.Error())
		return
	}
	if req.MsgType == "" {
		req.MsgType = "notice"
	}
	tenantID := middleware.GetTenantID(c)
	msg := mysql.AppMessage{
		TenantID: tenantID,
		UserID:   req.UserID,
		DeviceID: req.DeviceID,
		Title:    req.Title,
		Content:  req.Content,
		MsgType:  req.MsgType,
		SenderID: middleware.GetUserID(c),
	}
	if err := h.DB.Create(&msg).Error; err != nil {
		response.InternalError(c, err.Error())
		return
	}
	// Publish to Redis channel for real-time listeners.
	if payload, err := json.Marshal(msg); err == nil {
		_ = h.RDB.Publish(c.Request.Context(), fmt.Sprintf("t:%d:push", tenantID), payload).Err()
	}

	// Dispatch via FCM HTTP v1 to all matching device push_tokens.
	fcmSent := 0
	fcmFailed := 0
	if h.FCM.Enabled() {
		q := h.DB.Where("tenant_id = ? AND push_token <> ''", tenantID)
		if req.DeviceID > 0 {
			q = q.Where("id = ?", req.DeviceID)
		} else if req.UserID > 0 {
			q = q.Where("user_id = ?", req.UserID)
		}
		var targets []mysql.AppDevice
		if err := q.Find(&targets).Error; err == nil {
			data := map[string]string{
				"message_id": strconv.FormatUint(msg.ID, 10),
				"msg_type":   msg.MsgType,
			}
			for _, dev := range targets {
				if err := h.FCM.Send(c.Request.Context(), dev.PushToken, msg.Title, msg.Content, data); err != nil {
					log.Printf("[FCM] send to device %d failed: %v", dev.ID, err)
					fcmFailed++
				} else {
					fcmSent++
				}
			}
		}
	}

	response.OK(c, gin.H{
		"message":     msg,
		"fcm_enabled": h.FCM.Enabled(),
		"fcm_sent":    fcmSent,
		"fcm_failed":  fcmFailed,
	})
}
