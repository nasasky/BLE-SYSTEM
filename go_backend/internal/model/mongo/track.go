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

func EnsureIndexes(ctx context.Context, db *mongo.Database) error {
	tracks := db.Collection("position_tracks")
	_, err := tracks.Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{
			{Key: "tenant_id", Value: 1},
			{Key: "user_id", Value: 1},
			{Key: "recorded_at", Value: -1},
		},
		Options: options.Index().SetName("idx_tenant_user_recorded"),
	})
	return err
}
