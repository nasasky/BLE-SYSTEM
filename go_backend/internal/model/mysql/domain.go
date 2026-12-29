package mysql

import "time"

type Venue struct {
	ID        uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID  uint64    `gorm:"index;not null" json:"tenant_id"`
	Name      string    `gorm:"size:100;not null" json:"name"`
	Address   string    `gorm:"size:255" json:"address"`
	Latitude  float64   `json:"latitude"`
	Longitude float64   `json:"longitude"`
	Status    int8      `gorm:"default:1;not null" json:"status"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type Floor struct {
	ID          uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID    uint64    `gorm:"index;not null" json:"tenant_id"`
	VenueID     uint64    `gorm:"index;not null" json:"venue_id"`
	Name        string    `gorm:"size:64;not null" json:"name"`
	Level       int       `gorm:"default:1;not null" json:"level"`
	MapImageURL string    `gorm:"size:255" json:"map_image_url"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

type Beacon struct {
	ID             uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID       uint64    `gorm:"index;not null" json:"tenant_id"`
	VenueID        uint64    `gorm:"index;not null" json:"venue_id"`
	FloorID        uint64    `gorm:"index;default:0" json:"floor_id"`
	DeviceID       string    `gorm:"size:128;index;not null" json:"device_id"`
	Name           string    `gorm:"size:100;not null" json:"name"`
	AdvertisedName string    `gorm:"size:100" json:"advertised_name"`
	Latitude       float64   `gorm:"not null" json:"latitude"`
	Longitude      float64   `gorm:"not null" json:"longitude"`
	TxPower        int        `gorm:"default:-59;not null" json:"tx_power"`
	Status         int8       `gorm:"default:1;not null" json:"status"`
	// Latest observation snapshot (never overwrites registered latitude/longitude).
	LastSeenAt     *time.Time `json:"last_seen_at"`
	LastSeenBy     uint64     `gorm:"default:0" json:"last_seen_by"`
	LastRSSI       int        `gorm:"default:0" json:"last_rssi"`
	LastSeenLat    float64    `gorm:"default:0" json:"last_seen_lat"`
	LastSeenLng    float64    `gorm:"default:0" json:"last_seen_lng"`
	LastSeenAcc    float64    `gorm:"default:0" json:"last_seen_acc"`
	LastSeenIP     string     `gorm:"size:64" json:"last_seen_ip"`
	BatteryMv      int        `gorm:"default:0" json:"battery_mv"`
	TemperatureC   *float64   `json:"temperature_c"`
	LastAlertAt    *time.Time `json:"last_alert_at"`
	CreatedAt      time.Time  `json:"created_at"`
	UpdatedAt      time.Time  `json:"updated_at"`
}

// PatrolPoint links a physical BLE beacon to a named inspection checkpoint.
type PatrolPoint struct {
	ID          uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID    uint64    `gorm:"index;not null" json:"tenant_id"`
	VenueID     uint64    `gorm:"index;default:0" json:"venue_id"`
	BeaconID    uint64    `gorm:"index;not null" json:"beacon_id"`
	DeviceID    string    `gorm:"size:128;index;not null" json:"device_id"`
	Name        string    `gorm:"size:100;not null" json:"name"`
	TriggerRSSI int       `gorm:"default:-75;not null" json:"trigger_rssi"`
	CreatedAt   time.Time `json:"created_at"`
	UpdatedAt   time.Time `json:"updated_at"`
}

// PatrolTask assigns a list of checkpoints to a user with a deadline.
type PatrolTask struct {
	ID         uint64     `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID   uint64     `gorm:"index;not null" json:"tenant_id"`
	Title      string     `gorm:"size:120;not null" json:"title"`
	AssigneeID uint64     `gorm:"index;not null" json:"assignee_id"`
	PointIDs   string     `gorm:"size:500;not null" json:"point_ids"` // comma-separated patrol_point IDs
	DueAt      time.Time  `gorm:"index;not null" json:"due_at"`
	Status     string     `gorm:"size:24;default:'pending';not null" json:"status"` // pending | in_progress | completed | overdue
	AlertedAt  *time.Time `json:"alerted_at"`
	CreatedAt  time.Time  `json:"created_at"`
	UpdatedAt  time.Time  `json:"updated_at"`
}

// PatrolCheckin records an automatic BLE proximity check-in against a task checkpoint.
type PatrolCheckin struct {
	ID          uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID    uint64    `gorm:"index;not null" json:"tenant_id"`
	TaskID      uint64    `gorm:"index;not null" json:"task_id"`
	PointID     uint64    `gorm:"index;not null" json:"point_id"`
	UserID      uint64    `gorm:"index;not null" json:"user_id"`
	DeviceID    string    `gorm:"size:128;not null" json:"device_id"`
	RSSI        int       `json:"rssi"`
	CheckedInAt time.Time `json:"checked_in_at"`
}

// AppDevice stores mobile device metadata linked to a tenant user account.
type AppDevice struct {
	ID         uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID   uint64    `gorm:"index:idx_tenant_dev,priority:1;not null" json:"tenant_id"`
	UserID     uint64    `gorm:"index;not null" json:"user_id"`
	DeviceKey  string    `gorm:"size:128;index:idx_tenant_dev,priority:2;not null" json:"device_key"`
	Platform   string    `gorm:"size:32" json:"platform"`
	Model      string    `gorm:"size:100" json:"model"`
	OSVersion  string    `gorm:"size:100" json:"os_version"`
	AppVersion string    `gorm:"size:64" json:"app_version"`
	PushToken  string    `gorm:"size:255" json:"push_token"`
	LastSeenAt time.Time `json:"last_seen_at"`
	CreatedAt  time.Time `json:"created_at"`
	UpdatedAt  time.Time `json:"updated_at"`
}

// AppMessage stores push notifications delivered to a user, device, or whole tenant (user_id=0).
type AppMessage struct {
	ID        uint64    `gorm:"primaryKey;autoIncrement" json:"id"`
	TenantID  uint64    `gorm:"index;not null" json:"tenant_id"`
	UserID    uint64    `gorm:"index;not null;default:0" json:"user_id"` // 0 = broadcast to tenant
	DeviceID  uint64    `gorm:"default:0" json:"device_id"`
	Title     string    `gorm:"size:120;not null" json:"title"`
	Content   string    `gorm:"size:1000;not null" json:"content"`
	MsgType   string    `gorm:"size:32;default:'notice';not null" json:"msg_type"` // notice | alert | system
	SenderID  uint64    `gorm:"default:0" json:"sender_id"`
	IsRead    bool      `gorm:"default:false;not null" json:"is_read"`
	CreatedAt time.Time `json:"created_at"`
}
