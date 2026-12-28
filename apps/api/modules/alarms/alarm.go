package alarms

import (
	"time"
	"uuid"

	"go.laravel.com/db"
	"go.laravel.com/model"
)

type Alarm struct {
	model.Model

	ID     uuid.UUID `json:"id"`
	UserID int64     `json:"-"`
	// Time is the user's local time, as HH:MM.
	Time  string `json:"time"`
	Label string `json:"label"`
	// Weekdays run from 1 for Monday to 7 for Sunday. An empty list rings once.
	Weekdays  db.JSON[[]int] `json:"weekdays"`
	Enabled   bool           `json:"enabled"`
	CreatedAt time.Time      `json:"-"`
	UpdatedAt time.Time      `json:"updated_at"`
}
