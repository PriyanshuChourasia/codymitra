package accounts

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"time"

	"go.laravel.com/date"
	"go.laravel.com/model"

	"app/models"
)

// APITokenLifetime is how long a device stays logged in.
const APITokenLifetime = 90 * 24 * time.Hour

type APIToken struct {
	model.Model

	ID         int64      `json:"id"`
	UserID     int64      `json:"user_id"`
	DeviceName string     `json:"device_name"`
	TokenHash  string     `json:"-"`
	LastUsedAt *time.Time `json:"last_used_at"`
	ExpiresAt  time.Time  `json:"expires_at"`
	CreatedAt  time.Time  `json:"created_at"`
}

func (APIToken) TableName() string {
	return "api_tokens"
}

func HashAPIToken(token string) string {
	sum := sha256.Sum256([]byte(token))

	return hex.EncodeToString(sum[:])
}

// IssueToken logs a device in and returns its token, which can't be read
// again because only its hash is stored.
func IssueToken(ctx context.Context, user *models.User, deviceName string) (string, error) {
	random := make([]byte, 32)
	rand.Read(random)
	token := base64.RawURLEncoding.EncodeToString(random)

	err := model.Create(ctx, &APIToken{
		UserID:     user.ID,
		DeviceName: deviceName,
		TokenHash:  HashAPIToken(token),
		ExpiresAt:  date.Now(ctx).Add(APITokenLifetime),
	})

	return token, err
}
