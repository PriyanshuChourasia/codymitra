package rules

import (
	"context"
	"uuid"

	"go.laravel.com/validation"
)

// NotNilUUID rejects the all-zero UUID, which models replace with a new one.
type NotNilUUID struct{}

func (NotNilUUID) Validate(_ context.Context, field validation.Field) error {
	if field.Value == (uuid.UUID{}) {
		return field.Fail("The :attribute field is invalid.")
	}

	return nil
}
