package alarms

import (
	"context"

	"go.laravel.com/schema"
)

func CreateTable(ctx context.Context) error {
	return schema.Create(ctx, "alarms", func(table *schema.Blueprint) {
		table.UUID("id").Primary()
		table.ForeignID("user_id").Constrained().CascadeOnDelete()
		table.String("time").Length(5)
		table.String("label").Length(100)
		table.JSONB("weekdays")
		table.Boolean("enabled")
		table.Timestamps()

		table.Index("user_id")
	})
}
