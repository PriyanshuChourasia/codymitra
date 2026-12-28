package accounts

import (
	"context"

	"go.laravel.com/auth"
	"go.laravel.com/db"
	"go.laravel.com/hash"
	"go.laravel.com/model"
	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"

	"app/models"
	"app/rules"
)

type Registration struct {
	Name       string `json:"name"`
	Email      string `json:"email" transform:"lowercase"`
	Password   string `json:"password"`
	DeviceName string `json:"device_name"`
}

func (f *Registration) Rules() validation.Rules {
	return validation.For(f,
		rule.Field(&f.Name, rule.Required, rule.Max(255), rules.Text{}),
		rule.Field(&f.Email, rule.Required, rule.Email, rule.Max(255), model.Unique[models.User]()),
		rule.Field(&f.Password, rule.Required, rule.Password, hash.Password),
		rule.Field(&f.DeviceName, rule.Required, rule.Max(255), rules.Text{}),
	)
}

func Register(r *web.Request) *web.Response {
	form, err := r.Validate[Registration]()
	if err != nil {
		return web.Fail(err)
	}

	password, err := hash.Make(r, form.Password)
	if err != nil {
		return web.Fail(err)
	}

	user := models.User{Name: form.Name, Email: form.Email, Password: password}
	var token string
	err = db.Transaction(r, func(ctx context.Context) error {
		if err := model.Create(ctx, &user); err != nil {
			return err
		}

		token, err = IssueToken(ctx, &user, form.DeviceName)

		return err
	})
	if db.IsUniqueViolation(err) {
		return web.Invalid("email", "The email has already been taken.")
	}
	if err != nil {
		return web.Fail(err)
	}

	return web.Created(map[string]any{"data": map[string]any{"token": token, "user": user}})
}

type Credentials struct {
	Email      string `json:"email" transform:"lowercase"`
	Password   string `json:"password"`
	DeviceName string `json:"device_name"`
}

func (f *Credentials) Rules() validation.Rules {
	return validation.For(f,
		rule.Field(&f.Email, rule.Required, rule.Email, rule.Max(255)),
		rule.Field(&f.Password, rule.Required),
		rule.Field(&f.DeviceName, rule.Required, rule.Max(255), rules.Text{}),
	)
}

func Login(r *web.Request) *web.Response {
	form, err := r.Validate[Credentials]()
	if err != nil {
		return web.Fail(err)
	}

	user, err := auth.Validate[models.User](r, form.Email, form.Password)
	if err != nil {
		return web.Fail(err)
	}
	if user == nil {
		return web.Invalid("email", "These credentials do not match our records.")
	}

	token, err := IssueToken(r, user, form.DeviceName)
	if err != nil {
		return web.Fail(err)
	}

	return web.JSON(map[string]any{"data": map[string]any{"token": token, "user": user}})
}

func Logout(r *web.Request) *web.Response {
	_, err := model.Query[APIToken]().
		WhereEq("token_hash", HashAPIToken(r.BearerToken())).
		Delete(r)
	if err != nil {
		return web.Fail(err)
	}

	return web.NoContent()
}

func Me(r *web.Request) *web.Response {
	return web.JSON(map[string]any{"data": models.CurrentUser(r)})
}
