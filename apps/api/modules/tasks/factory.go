package tasks

import (
	"go.laravel.com/factory"
)

var Factory = factory.New(func(fake *factory.Faker) Task {
	return Task{
		Title:    "Drink water",
		Repeat:   RepeatNever,
		Priority: PriorityNormal,
	}
})
