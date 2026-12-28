package rules

import (
	"context"
	"strings"

	"go.laravel.com/validation"
)

// Text rejects the NUL character, which PostgreSQL can't store in text.
type Text struct{}

func (Text) Validate(_ context.Context, field validation.Field) error {
	if strings.ContainsRune(field.String(), 0) {
		return field.Fail("The :attribute field contains an invalid character.")
	}

	return nil
}
