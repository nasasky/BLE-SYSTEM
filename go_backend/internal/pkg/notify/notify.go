package notify

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"math"
	"strconv"
	"time"

	"github.com/redis/go-redis/v9"
	"gorm.io/gorm"

	"go_backend/internal/model/mysql"
	"go_backend/internal/pkg/fcm"
)

// Dispatch creates an AppMessage row, publishes to Redis t:{tenant}:push,
// and dispatches via FCM HTTP v1 to matching device tokens.
func Dispatch(ctx context.Context, db *gorm.DB, rdb *redis.Client, fcmClient *fcm.Client, msg *mysql.AppMessage) (int, int) {
	if err := db.WithContext(ctx).Create(msg).Error; err != nil {
		log.Printf("[notify] save message failed: %v", err)
		return 0, 0
	}
	if rdb != nil {
		if payload, err := json.Marshal(msg); err == nil {
			_ = rdb.Publish(ctx, fmt.Sprintf("t:%d:push", msg.TenantID), payload).Err()
		}
	}
	sent, failed := 0, 0
	if fcmClient.Enabled() {
		q := db.WithContext(ctx).Where("tenant_id = ? AND push_token <> ''", msg.TenantID)
		if msg.DeviceID > 0 {
			q = q.Where("id = ?", msg.DeviceID)
		} else if msg.UserID > 0 {
			q = q.Where("user_id = ?", msg.UserID)
		}
		var targets []mysql.AppDevice
		if err := q.Find(&targets).Error; err == nil {
			data := map[string]string{
				"message_id": strconv.FormatUint(msg.ID, 10),
				"msg_type":   msg.MsgType,
			}
			for _, dev := range targets {
				if err := fcmClient.Send(ctx, dev.PushToken, msg.Title, msg.Content, data); err != nil {
					log.Printf("[FCM] send to device %d failed: %v", dev.ID, err)
					failed++
				} else {
					sent++
				}
			}
		}
	}
	return sent, failed
}

func HaversineMeters(lat1, lng1, lat2, lng2 float64) float64 {
	const R = 6371000.0
	toRad := func(d float64) float64 { return d * math.Pi / 180.0 }
	dLat := toRad(lat2 - lat1)
	dLng := toRad(lng2 - lng1)
	a := math.Sin(dLat/2)*math.Sin(dLat/2) +
		math.Cos(toRad(lat1))*math.Cos(toRad(lat2))*math.Sin(dLng/2)*math.Sin(dLng/2)
	return 2 * R * math.Atan2(math.Sqrt(a), math.Sqrt(1-a))
}

// StartOverduePatrolWatcher periodically checks overdue patrol tasks and sends FCM alerts.
func StartOverduePatrolWatcher(ctx context.Context, db *gorm.DB, rdb *redis.Client, fcmClient *fcm.Client) {
	ticker := time.NewTicker(1 * time.Minute)
	go func() {
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				checkOverduePatrols(ctx, db, rdb, fcmClient)
			}
		}
	}()
}

func checkOverduePatrols(ctx context.Context, db *gorm.DB, rdb *redis.Client, fcmClient *fcm.Client) {
	now := time.Now()
	var tasks []mysql.PatrolTask
	if err := db.WithContext(ctx).
		Where("status IN ? AND due_at < ? AND alerted_at IS NULL", []string{"pending", "in_progress"}, now).
		Find(&tasks).Error; err != nil {
		return
	}
	for _, t := range tasks {
		_ = db.WithContext(ctx).Model(&mysql.PatrolTask{}).Where("id = ?", t.ID).Updates(map[string]any{
			"status":     "overdue",
			"alerted_at": now,
		}).Error
		Dispatch(ctx, db, rdb, fcmClient, &mysql.AppMessage{
			TenantID: t.TenantID,
			UserID:   t.AssigneeID,
			Title:    "巡检任务漏检提醒",
			Content:  fmt.Sprintf("任务「%s」已超过截止时间仍未完成，请及时处理。", t.Title),
			MsgType:  "alert",
		})
	}
}
