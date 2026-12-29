package mongo

import (
	"context"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

type PositionTrack struct {
	ID             bson.ObjectID `bson:"_id,omitempty" json:"id"`
	TenantID       uint64        `bson:"tenant_id" json:"tenant_id"`
	UserID         uint64        `bson:"user_id" json:"user_id"`
	Source         string        `bson:"source" json:"source"` // gps | ble
	Latitude       float64       `bson:"latitude" json:"latitude"`
	Longitude      float64       `bson:"longitude" json:"longitude"`
	AccuracyMeters float64       `bson:"accuracy_meters" json:"accuracy_meters"`
	Confidence     float64       `bson:"confidence" json:"confidence"`
	BeaconCount    int           `bson:"beacon_count" json:"beacon_count"`
	RecordedAt     time.Time     `bson:"recorded_at" json:"recorded_at"`
	CreatedAt      time.Time     `bson:"created_at" json:"created_at"`
}

// BeaconReportLog stores historical BLE beacon observation reports in MongoDB.
type BeaconReportLog struct {
	ID           bson.ObjectID `bson:"_id,omitempty" json:"id"`
	TenantID     uint64        `bson:"tenant_id" json:"tenant_id"`
	BeaconID     uint64        `bson:"beacon_id" json:"beacon_id"`
	BeaconName   string        `bson:"beacon_name" json:"beacon_name"`
	DeviceID     string        `bson:"device_id" json:"device_id"`
	UserID       uint64        `bson:"user_id" json:"user_id"`
	Username     string        `bson:"username" json:"username"`
	Nickname     string        `bson:"nickname" json:"nickname"`
	RSSI         int           `bson:"rssi" json:"rssi"`
	TxPower      int           `bson:"tx_power" json:"tx_power"`
	DistanceM    float64       `bson:"distance_m" json:"distance_m"`
	Latitude     float64       `bson:"latitude" json:"latitude"`
	Longitude    float64       `bson:"longitude" json:"longitude"`
	Accuracy     float64       `bson:"accuracy" json:"accuracy"`
	BatteryMv    int           `bson:"battery_mv" json:"battery_mv"`
	TemperatureC *float64      `bson:"temperature_c,omitempty" json:"temperature_c,omitempty"`
	ClientIP     string        `bson:"client_ip" json:"client_ip"`
	Reason       string        `bson:"reason" json:"reason"` // first_seen | signal_change | heartbeat
	ReportedAt   time.Time     `bson:"reported_at" json:"reported_at"`
}

func EnsureIndexes(ctx context.Context, db *mongo.Database) error {
	tracks := db.Collection("position_tracks")
	if _, err := tracks.Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{
			{Key: "tenant_id", Value: 1},
			{Key: "user_id", Value: 1},
			{Key: "recorded_at", Value: -1},
		},
		Options: options.Index().SetName("idx_tenant_user_recorded"),
	}); err != nil {
		return err
	}

	reports := db.Collection("beacon_report_logs")
	_, err := reports.Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{
			{Key: "tenant_id", Value: 1},
			{Key: "reported_at", Value: -1},
		},
		Options: options.Index().SetName("idx_tenant_reported"),
	})
	return err
}
