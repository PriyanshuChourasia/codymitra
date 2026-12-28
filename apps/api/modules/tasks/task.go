package tasks

import (
	"time"
	"uuid"

	"go.laravel.com/date"
	"go.laravel.com/model"
)

type Repeat string

const (
	RepeatNever Repeat = "never"
	RepeatDaily Repeat = "daily"
)

type Priority string

const (
	PriorityNormal Priority = "normal"
	PriorityHigh   Priority = "high"
)

type Task struct {
	model.Model

	ID      uuid.UUID  `json:"id"`
	UserID  int64      `json:"-"`
	Title   string     `json:"title"`
	Details string     `json:"details"`
	Date    *date.Date `json:"date"`
	// ReminderTime is the user's local time, as HH:MM.
	ReminderTime *string  `json:"reminder_time"`
	Repeat       Repeat   `json:"repeat"`
	Priority     Priority `json:"priority"`
	// CompletedOn is the user's local date. A daily task is done only on that day.
	CompletedOn *date.Date `json:"completed_on"`
	CreatedAt   time.Time  `json:"-"`
	UpdatedAt   time.Time  `json:"updated_at"`
}
