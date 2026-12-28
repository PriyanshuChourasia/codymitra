package tasks

import (
	"context"

	"go.laravel.com/schema"
)

func CreateTable(ctx context.Context) error {
	return schema.Create(ctx, "tasks", func(table *schema.Blueprint) {
		table.UUID("id").Primary()
		table.ForeignID("user_id").Constrained().CascadeOnDelete()
		table.String("title").Length(200)
		table.Text("details")
		table.Date("date").Nullable()
		table.String("reminder_time").Length(5).Nullable()
		table.Enum("repeat", "never", "daily")
		table.Enum("priority", "normal", "high")
		table.Date("completed_on").Nullable()
		table.Timestamps()

		table.Index("user_id")
	})
}
