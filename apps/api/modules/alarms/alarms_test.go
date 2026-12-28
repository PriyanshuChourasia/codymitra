package alarms_test

import (
	"strings"
	"testing"
	"time"
	"uuid"

	"go.laravel.com/db"
	"go.laravel.com/model"

	"app/database/factories"
	"app/modules/accounts"
	"app/modules/alarms"
	"app/tests"
)

func alarm(changes map[string]any) map[string]any {
	return tests.With(map[string]any{
		"id":       tests.NewID,
		"time":     "06:30",
		"label":    "Wake up",
		"weekdays": []int{1, 2, 3, 4, 5},
		"enabled":  true,
	}, changes)
}

func TestAlarmsAreListedByTimeForTheirOwner(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	for _, time := range []string{"22:15", "06:30", "08:00"} {
		client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID, a.Time = user.ID, time })
	}
	client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID = other.ID })

	client.ActingAs(&user).GetJSON("/api/v1/alarms").AssertOK().
		AssertJSONCount("data", 3).
		AssertJSONPath("data.0.time", "06:30").
		AssertJSONPath("data.1.time", "08:00").
		AssertJSONPath("data.2.time", "22:15")
}

func TestAnEmptyAlarmListIsAnArray(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.ActingAs(&user).GetJSON("/api/v1/alarms").AssertOK().AssertExactJSON(map[string]any{"data": []any{}})
}

func TestAnAlarmCanBeCreated(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	client.TravelTo(time.Date(2026, 12, 27, 8, 30, 0, 0, time.UTC))

	client.ActingAs(&user).PostJSON("/api/v1/alarms", alarm(nil)).AssertCreated().
		AssertExactJSON(map[string]any{"data": alarm(map[string]any{"updated_at": "2026-12-27T08:30:00Z"})})

	client.AssertDatabaseHas("alarms", db.Values{"id": tests.NewID, "user_id": user.ID, "time": "06:30"})
}

func TestAnAlarmMayRingOnceWithoutALabel(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	client.ActingAs(&user).
		PostJSON("/api/v1/alarms", alarm(map[string]any{"label": tests.Missing, "weekdays": []int{}})).
		AssertCreated().
		AssertJSONPath("data.label", "").
		AssertJSONPath("data.weekdays", []any{})
}

func TestCreatingAnAlarmAgainReturnsTheStoredAlarm(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	client.ActingAs(&user).PostJSON("/api/v1/alarms", alarm(nil)).AssertCreated()

	client.ActingAs(&user).
		PostJSON("/api/v1/alarms", alarm(map[string]any{"id": strings.ToUpper(tests.NewID), "label": "Changed"})).
		AssertOK().
		AssertJSONPath("data.label", "Wake up")

	client.AssertDatabaseCount("alarms", 1)
}

func TestAnAlarmCannotTakeAnotherUsersID(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	taken := client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID, a.Label = other.ID, "Private" })

	client.ActingAs(&user).PostJSON("/api/v1/alarms", alarm(map[string]any{"id": taken.ID})).
		AssertUnprocessable().
		AssertInvalid("id").
		AssertDontSee("Private")

	client.AssertDatabaseCount("alarms", 1)
}

func TestAlarmsRejectInvalidInput(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	for name, test := range map[string]struct {
		field string
		value any
		error string
	}{
		"missing id":          {"id", tests.Missing, "id"},
		"malformed id":        {"id", "alarm-1", "id"},
		"nil id":              {"id", uuid.UUID{}, "id"},
		"missing time":        {"time", tests.Missing, "time"},
		"hour out of range":   {"time", "24:00", "time"},
		"short time":          {"time", "6:30", "time"},
		"time with seconds":   {"time", "06:30:00", "time"},
		"long label":          {"label", strings.Repeat("a", 101), "label"},
		"unstorable label":    {"label", "a\x00b", "label"},
		"missing weekdays":    {"weekdays", tests.Missing, "weekdays"},
		"weekday below range": {"weekdays", []int{0}, "weekdays.0"},
		"weekday above range": {"weekdays", []int{1, 8}, "weekdays.1"},
		"repeated weekday":    {"weekdays", []int{1, 1}, "weekdays.1"},
		"null weekday":        {"weekdays", []any{nil}, "weekdays.0"},
		"missing enabled":     {"enabled", tests.Missing, "enabled"},
	} {
		t.Run(name, func(t *testing.T) {
			client.ActingAs(&user).PostJSON("/api/v1/alarms", alarm(map[string]any{test.field: test.value})).
				AssertUnprocessable().
				AssertInvalid(test.error)
		})
	}

	client.AssertDatabaseCount("alarms", 0)
}

func TestAnAlarmCanBeReplaced(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	stored := client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID = user.ID })
	url := "/api/v1/alarms/" + stored.ID.String()

	changes := map[string]any{"id": tests.Missing, "time": "07:00", "label": "", "weekdays": []int{6, 7}, "enabled": false}
	client.ActingAs(&user).PutJSON(url, alarm(changes)).AssertOK().
		AssertJSONPath("data.id", stored.ID.String()).
		AssertJSONPath("data.time", "07:00").
		AssertJSONPath("data.label", "").
		AssertJSONPath("data.enabled", false)
	client.AssertDatabaseHas("alarms", db.Values{"id": stored.ID, "time": "07:00", "label": "", "enabled": false})

	client.ActingAs(&user).PutJSON(url, alarm(map[string]any{"time": "25:00"})).AssertUnprocessable().AssertInvalid("time")
}

func TestAnAlarmCanBeDeleted(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	stored := client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID = user.ID })
	url := "/api/v1/alarms/" + stored.ID.String()

	client.ActingAs(&user).DeleteJSON(url, nil).AssertNoContent()
	client.ActingAs(&user).DeleteJSON(url, nil).AssertNotFound()

	client.AssertModelMissing(&stored)
}

func TestAnotherUsersAlarmIsNotFound(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	stored := client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID = other.ID })

	for _, id := range []string{stored.ID.String(), tests.NewID, "not-a-uuid"} {
		client.ActingAs(&user).PutJSON("/api/v1/alarms/"+id, alarm(nil)).AssertNotFound()
		client.ActingAs(&user).DeleteJSON("/api/v1/alarms/"+id, nil).AssertNotFound()
	}

	client.AssertDatabaseHas("alarms", db.Values{"id": stored.ID, "label": stored.Label})
}

func TestDeletingAUserDeletesTheirAlarmsAndTokens(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	client.Create(alarms.Factory, func(a *alarms.Alarm) { a.UserID = user.ID })
	if _, err := accounts.IssueToken(client.Context(), &user, "Pixel 9"); err != nil {
		t.Fatal(err)
	}

	if err := model.Delete(client.Context(), &user); err != nil {
		t.Fatal(err)
	}

	client.AssertDatabaseCount("alarms", 0)
	client.AssertDatabaseCount("api_tokens", 0)
}
