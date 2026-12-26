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
	TxPower        int       `gorm:"default:-59;not null" json:"tx_power"`
	Status         int8      `gorm:"default:1;not null" json:"status"`
	CreatedAt      time.Time `json:"created_at"`
	UpdatedAt      time.Time `json:"updated_at"`
}
