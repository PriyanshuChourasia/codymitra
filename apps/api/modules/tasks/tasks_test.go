package tasks_test

import (
	"strings"
	"testing"
	"time"

	"go.laravel.com/db"
	"go.laravel.com/model"

	"app/database/factories"
	"app/modules/tasks"
	"app/tests"
)

func task(changes map[string]any) map[string]any {
	return tests.With(map[string]any{
		"id":            tests.NewID,
		"title":         "Drink water",
		"details":       "",
		"date":          nil,
		"reminder_time": "09:00",
		"repeat":        "daily",
		"priority":      "normal",
		"completed_on":  "2026-12-27",
	}, changes)
}

func TestTasksAreListedForTheirOwner(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	client.ActingAs(&user).GetJSON("/api/v1/tasks").AssertOK().AssertExactJSON(map[string]any{"data": []any{}})

	for _, title := range []string{"First", "Second"} {
		client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID, task.Title = user.ID, title })
		client.Travel(time.Second)
	}
	client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID = other.ID })

	client.ActingAs(&user).GetJSON("/api/v1/tasks").AssertOK().
		AssertJSONCount("data", 2).
		AssertJSONPath("data.0.title", "First").
		AssertJSONPath("data.1.title", "Second")
}

func TestATaskCanBeCreated(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	client.TravelTo(time.Date(2026, 12, 27, 8, 30, 0, 0, time.UTC))

	client.ActingAs(&user).PostJSON("/api/v1/tasks", task(nil)).AssertCreated().
		AssertExactJSON(map[string]any{"data": task(map[string]any{"updated_at": "2026-12-27T08:30:00Z"})})

	client.AssertDatabaseHas("tasks", db.Values{"id": tests.NewID, "user_id": user.ID, "title": "Drink water"})
}

func TestATaskNeedsOnlyATitleRepeatAndPriority(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.ActingAs(&user).PostJSON("/api/v1/tasks", map[string]any{
		"id": tests.NewID, "title": "Pay the bill", "repeat": "never", "priority": "high",
	}).AssertCreated().
		AssertJSONPath("data.details", "").
		AssertJSONPath("data.date", nil).
		AssertJSONPath("data.reminder_time", nil).
		AssertJSONPath("data.completed_on", nil)
}

func TestCreatingATaskAgainReturnsTheStoredTask(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	client.ActingAs(&user).PostJSON("/api/v1/tasks", task(nil)).AssertCreated()

	client.ActingAs(&user).PostJSON("/api/v1/tasks", task(map[string]any{"title": "Changed"})).
		AssertOK().
		AssertJSONPath("data.title", "Drink water")

	client.AssertDatabaseCount("tasks", 1)
}

func TestATaskCannotTakeAnotherUsersID(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	taken := client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID, task.Title = other.ID, "Private" })

	client.ActingAs(&user).PostJSON("/api/v1/tasks", task(map[string]any{"id": taken.ID})).
		AssertUnprocessable().
		AssertInvalid("id").
		AssertDontSee("Private")

	client.AssertDatabaseCount("tasks", 1)
}

func TestTasksRejectInvalidInput(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	for name, test := range map[string]struct {
		changes map[string]any
		field   string
	}{
		"missing id":                     {map[string]any{"id": tests.Missing}, "id"},
		"malformed id":                   {map[string]any{"id": "task-1"}, "id"},
		"missing title":                  {map[string]any{"title": tests.Missing}, "title"},
		"blank title":                    {map[string]any{"title": "  "}, "title"},
		"long title":                     {map[string]any{"title": strings.Repeat("a", 201)}, "title"},
		"long details":                   {map[string]any{"details": strings.Repeat("a", 5001)}, "details"},
		"unstorable details":             {map[string]any{"details": "a\x00b"}, "details"},
		"impossible date":                {map[string]any{"date": "2026-02-30"}, "date"},
		"timestamp as date":              {map[string]any{"date": "2026-12-27T00:00:00Z"}, "date"},
		"year zero":                      {map[string]any{"date": "0000-01-01"}, "date"},
		"invalid reminder":               {map[string]any{"reminder_time": "9:00"}, "reminder_time"},
		"unknown repeat":                 {map[string]any{"repeat": "weekly"}, "repeat"},
		"missing repeat":                 {map[string]any{"repeat": tests.Missing}, "repeat"},
		"unknown priority":               {map[string]any{"priority": "low"}, "priority"},
		"invalid completion":             {map[string]any{"completed_on": "today"}, "completed_on"},
		"completion in year zero":        {map[string]any{"completed_on": "0000-01-01"}, "completed_on"},
		"one-time reminder without date": {map[string]any{"repeat": "never"}, "date"},
	} {
		t.Run(name, func(t *testing.T) {
			client.ActingAs(&user).PostJSON("/api/v1/tasks", task(test.changes)).
				AssertUnprocessable().
				AssertInvalid(test.field)
		})
	}

	client.AssertDatabaseCount("tasks", 0)
}

func TestATaskCanBeCompletedAndReopened(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	stored := client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID = user.ID })
	url := "/api/v1/tasks/" + stored.ID.String()

	changes := map[string]any{"title": "Call Amma", "repeat": "never", "date": "2026-12-28", "completed_on": "2026-12-27"}
	client.ActingAs(&user).PutJSON(url, task(changes)).AssertOK().
		AssertJSONPath("data.id", stored.ID.String()).
		AssertJSONPath("data.title", "Call Amma").
		AssertJSONPath("data.date", "2026-12-28").
		AssertJSONPath("data.completed_on", "2026-12-27")

	changes["completed_on"] = nil
	client.ActingAs(&user).PutJSON(url, task(changes)).AssertOK().AssertJSONPath("data.completed_on", nil)
	client.AssertDatabaseHas("tasks", db.Values{"id": stored.ID, "title": "Call Amma", "completed_on": nil})

	client.ActingAs(&user).PutJSON(url, task(map[string]any{"title": ""})).AssertUnprocessable().AssertInvalid("title")
}

func TestATaskCanBeDeleted(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	stored := client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID = user.ID })
	url := "/api/v1/tasks/" + stored.ID.String()

	client.ActingAs(&user).DeleteJSON(url, nil).AssertNoContent()
	client.ActingAs(&user).DeleteJSON(url, nil).AssertNotFound()

	client.AssertModelMissing(&stored)
}

func TestAnotherUsersTaskIsNotFound(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	stored := client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID = other.ID })

	for _, id := range []string{stored.ID.String(), tests.NewID, "not-a-uuid"} {
		client.ActingAs(&user).PutJSON("/api/v1/tasks/"+id, task(nil)).AssertNotFound()
		client.ActingAs(&user).DeleteJSON("/api/v1/tasks/"+id, nil).AssertNotFound()
	}

	client.AssertDatabaseHas("tasks", db.Values{"id": stored.ID, "title": stored.Title})
}

func TestDeletingAUserDeletesTheirTasks(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	client.Create(tasks.Factory, func(task *tasks.Task) { task.UserID = user.ID })

	if err := model.Delete(client.Context(), &user); err != nil {
		t.Fatal(err)
	}

	client.AssertDatabaseCount("tasks", 0)
}
