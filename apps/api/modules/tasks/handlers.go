package tasks

import (
	"net/http"
	"uuid"

	"go.laravel.com/date"
	"go.laravel.com/db"
	"go.laravel.com/model"
	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"

	"app/models"
	"app/rules"
)

type TaskInput struct {
	ID           uuid.UUID  `json:"id"`
	Title        string     `json:"title"`
	Details      string     `json:"details"`
	Date         *date.Date `json:"date"`
	ReminderTime *string    `json:"reminder_time"`
	Repeat       Repeat     `json:"repeat"`
	Priority     Priority   `json:"priority"`
	CompletedOn  *date.Date `json:"completed_on"`
}

func (f *TaskInput) Rules(r *web.Request) (validation.Rules, error) {
	needsDate := f.Repeat == RepeatNever && f.ReminderTime != nil

	return validation.For(f,
		rule.Field(&f.ID, rule.When(r.Method == http.MethodPost, rule.Required, rules.NotNilUUID{})),
		rule.Field(&f.Title, rule.Required, rule.Max(200), rules.Text{}),
		rule.Field(&f.Details, rule.Max(5000), rules.Text{}),
		rule.Field(&f.Date, rule.When(needsDate, rule.Required.Message("A one-time task with a reminder needs a date."))),
		rule.Field(&f.ReminderTime, rules.TimeOfDay),
		rule.Field(&f.Repeat, rule.Required, rule.In(RepeatNever, RepeatDaily)),
		rule.Field(&f.Priority, rule.Required, rule.In(PriorityNormal, PriorityHigh)),
		rule.Field(&f.CompletedOn),
	), nil
}

func (f *TaskInput) values() db.Values {
	return db.Values{
		"title":         f.Title,
		"details":       f.Details,
		"date":          f.Date,
		"reminder_time": f.ReminderTime,
		"repeat":        f.Repeat,
		"priority":      f.Priority,
		"completed_on":  f.CompletedOn,
	}
}

func Index(r *web.Request) *web.Response {
	tasks, err := owned(r).OrderBy("created_at").OrderBy("id").Get(r)
	if err != nil {
		return web.Fail(err)
	}

	return web.JSON(map[string]any{"data": tasks})
}

func Store(r *web.Request) *web.Response {
	form, err := r.Validate[TaskInput]()
	if err != nil {
		return web.Fail(err)
	}

	user := models.CurrentUser(r)
	values := form.values()
	values["user_id"] = user.ID

	task, created, err := model.FirstOrCreate[Task](r, db.Values{"id": form.ID}, values)
	if err != nil {
		return web.Fail(err)
	}
	if task.UserID != user.ID {
		return web.Invalid("id", "The id field is invalid.")
	}
	if !created {
		return web.JSON(map[string]any{"data": task})
	}

	return web.Created(map[string]any{"data": task})
}

func Update(r *web.Request) *web.Response {
	task, err := owned(r).FromRoute(r)
	if err != nil {
		return web.Fail(err)
	}

	form, err := r.Validate[TaskInput]()
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Update(r, &task, form.values()); err != nil {
		return web.Fail(err)
	}

	return web.JSON(map[string]any{"data": task})
}

func Destroy(r *web.Request) *web.Response {
	task, err := owned(r).FromRoute(r)
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Delete(r, &task); err != nil {
		return web.Fail(err)
	}

	return web.NoContent()
}

func owned(r *web.Request) *model.Builder[Task] {
	return model.Query[Task]().WhereEq("user_id", models.CurrentUser(r).ID)
}
