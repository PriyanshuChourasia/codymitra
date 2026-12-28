package alarms

import (
	"net/http"
	"uuid"

	"go.laravel.com/db"
	"go.laravel.com/model"
	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"

	"app/models"
	"app/rules"
)

type AlarmInput struct {
	ID       uuid.UUID `json:"id"`
	Time     string    `json:"time"`
	Label    string    `json:"label"`
	Weekdays []int     `json:"weekdays"`
	Enabled  bool      `json:"enabled"`
}

func (f *AlarmInput) Rules(r *web.Request) (validation.Rules, error) {
	return validation.For(f,
		rule.Field(&f.ID, rule.When(r.Method == http.MethodPost, rule.Required, rules.NotNilUUID{})),
		rule.Field(&f.Time, rule.Required, rules.TimeOfDay),
		rule.Field(&f.Label, rule.Max(100), rules.Text{}),
		rule.Field(&f.Weekdays, rule.Present, rule.Each(rule.Required, rule.Between(1, 7), rule.Distinct)),
		rule.Field(&f.Enabled, rule.Required),
	), nil
}

func (f *AlarmInput) values() db.Values {
	return db.Values{
		"time":     f.Time,
		"label":    f.Label,
		"weekdays": db.NewJSON(f.Weekdays),
		"enabled":  f.Enabled,
	}
}

func Index(r *web.Request) *web.Response {
	alarms, err := owned(r).OrderBy("time").OrderBy("id").Get(r)
	if err != nil {
		return web.Fail(err)
	}

	return web.JSON(map[string]any{"data": alarms})
}

func Store(r *web.Request) *web.Response {
	form, err := r.Validate[AlarmInput]()
	if err != nil {
		return web.Fail(err)
	}

	user := models.CurrentUser(r)
	values := form.values()
	values["user_id"] = user.ID

	alarm, created, err := model.FirstOrCreate[Alarm](r, db.Values{"id": form.ID}, values)
	if err != nil {
		return web.Fail(err)
	}
	if alarm.UserID != user.ID {
		return web.Invalid("id", "The id field is invalid.")
	}
	if !created {
		return web.JSON(map[string]any{"data": alarm})
	}

	return web.Created(map[string]any{"data": alarm})
}

func Update(r *web.Request) *web.Response {
	alarm, err := owned(r).FromRoute(r)
	if err != nil {
		return web.Fail(err)
	}

	form, err := r.Validate[AlarmInput]()
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Update(r, &alarm, form.values()); err != nil {
		return web.Fail(err)
	}

	return web.JSON(map[string]any{"data": alarm})
}

func Destroy(r *web.Request) *web.Response {
	alarm, err := owned(r).FromRoute(r)
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Delete(r, &alarm); err != nil {
		return web.Fail(err)
	}

	return web.NoContent()
}

func owned(r *web.Request) *model.Builder[Alarm] {
	return model.Query[Alarm]().WhereEq("user_id", models.CurrentUser(r).ID)
}
