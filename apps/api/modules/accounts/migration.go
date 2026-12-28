package accounts

import (
	"context"

	"go.laravel.com/schema"
)

func CreateAPITokensTable(ctx context.Context) error {
	return schema.Create(ctx, "api_tokens", func(table *schema.Blueprint) {
		table.ID()
		table.ForeignID("user_id").Constrained().CascadeOnDelete()
		table.String("device_name")
		table.String("token_hash").Length(64).Unique()
		table.Timestamp("last_used_at").Nullable()
		table.Timestamp("expires_at")
		table.Timestamp("created_at")

		table.Index("user_id")
	})
}
