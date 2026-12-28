package alarms

import (
	"go.laravel.com/db"
	"go.laravel.com/factory"
)

var Factory = factory.New(func(fake *factory.Faker) Alarm {
	return Alarm{
		Time:     "06:30",
		Label:    "Wake up",
		Weekdays: db.NewJSON([]int{1, 2, 3, 4, 5}),
		Enabled:  true,
	}
})
