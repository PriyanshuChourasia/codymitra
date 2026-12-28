package accounts

import (
	"time"

	"go.laravel.com/auth"
	"go.laravel.com/date"
	"go.laravel.com/db"
	"go.laravel.com/model"
	"go.laravel.com/web"

	"app/models"
)

// Authenticate is the request guard that finds a bearer token's user.
func Authenticate(r *web.Request) (*models.User, error) {
	bearer := r.BearerToken()
	if bearer == "" {
		return nil, nil
	}

	now := date.Now(r)
	token, err := auth.Found(findToken(r, bearer, now))
	if token == nil || err != nil {
		return nil, err
	}

	if token.LastUsedAt == nil || now.Sub(*token.LastUsedAt) >= time.Minute {
		_, err := model.Query[APIToken]().
			WhereEq("id", token.ID).
			Update(r, db.Values{"last_used_at": now})
		if err != nil {
			return nil, err
		}
	}

	user, err := model.Find[models.User](r, token.UserID)

	return auth.Found(&user, err)
}

func findToken(r *web.Request, bearer string, now time.Time) (*APIToken, error) {
	token, err := model.Query[APIToken]().
		WhereEq("token_hash", HashAPIToken(bearer)).
		WhereGt("expires_at", now).
		First(r)

	return &token, err
}
