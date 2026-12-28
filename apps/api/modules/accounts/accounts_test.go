package accounts_test

import (
	"testing"

	"go.laravel.com/db"
	"go.laravel.com/laraveltest"
	"go.laravel.com/model"

	"app/database/factories"
	"app/models"
	"app/modules/accounts"
	"app/tests"
)

func registration(changes map[string]any) map[string]any {
	return tests.With(map[string]any{
		"name":        "Asha",
		"email":       "asha@example.com",
		"password":    "correct horse",
		"device_name": "Pixel 9",
	}, changes)
}

func issueToken(t *testing.T, client *laraveltest.Client, user *models.User) string {
	t.Helper()

	token, err := accounts.IssueToken(client.Context(), user, "Pixel 9")
	if err != nil {
		t.Fatal(err)
	}

	return token
}

type session struct {
	Data struct {
		Token string `json:"token"`
		User  struct {
			ID    int64  `json:"id"`
			Email string `json:"email"`
		} `json:"user"`
	} `json:"data"`
}

func TestAPersonCanRegister(t *testing.T) {
	client := tests.New(t)

	response := client.PostJSON("/api/v1/auth/register", registration(map[string]any{"email": "Asha@Example.com"})).
		AssertCreated().
		AssertDontSee("password")
	registered := response.JSON[session]()

	client.AssertDatabaseHas("users", db.Values{"id": registered.Data.User.ID, "email": "asha@example.com"})
	client.AssertDatabaseHas("api_tokens", db.Values{
		"user_id":     registered.Data.User.ID,
		"device_name": "Pixel 9",
		"token_hash":  accounts.HashAPIToken(registered.Data.Token),
	})
	client.AssertDatabaseMissing("api_tokens", db.Values{"token_hash": registered.Data.Token})

	client.WithToken(registered.Data.Token).GetJSON("/api/v1/me").
		AssertOK().
		AssertSee("asha@example.com").
		AssertDontSee("password")
}

func TestRegistrationRejectsInvalidInput(t *testing.T) {
	for name, test := range map[string]struct {
		field string
		value any
	}{
		"missing name":        {"name", tests.Missing},
		"invalid email":       {"email", "asha"},
		"taken email":         {"email", "TAKEN@example.com"},
		"short password":      {"password", "1234567"},
		"missing device name": {"device_name", tests.Missing},
		"unstorable name":     {"name", "a\x00b"},
	} {
		t.Run(name, func(t *testing.T) {
			client := tests.New(t)
			client.Create(factories.User, func(u *models.User) { u.Email = "taken@example.com" })

			client.PostJSON("/api/v1/auth/register", registration(map[string]any{test.field: test.value})).
				AssertUnprocessable().
				AssertInvalid(test.field)

			client.AssertDatabaseCount("users", 1)
		})
	}
}

func TestAUserCanLogInOnSeveralDevices(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	for _, device := range []string{"Pixel 9", "iPad"} {
		login := client.PostJSON("/api/v1/auth/login", map[string]any{
			"email": user.Email, "password": "password", "device_name": device,
		}).AssertOK().JSON[session]()

		client.WithToken(login.Data.Token).GetJSON("/api/v1/me").AssertOK()
	}

	client.AssertDatabaseCount("api_tokens", 2)
}

func TestLoginGivesOneErrorForAnUnknownEmailAndAWrongPassword(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)

	for _, credentials := range [][2]string{
		{"nobody@example.com", "password"},
		{user.Email, "wrong password"},
	} {
		client.PostJSON("/api/v1/auth/login", map[string]any{
			"email": credentials[0], "password": credentials[1], "device_name": "Pixel 9",
		}).AssertUnprocessable().AssertExactJSON(map[string]any{
			"message": "These credentials do not match our records.",
			"errors":  map[string]any{"email": []string{"These credentials do not match our records."}},
		})
	}
}

func TestLoggingOutRemovesOnlyTheCurrentToken(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	phone, tablet := issueToken(t, client, &user), issueToken(t, client, &user)

	client.WithToken(phone).PostJSON("/api/v1/auth/logout", nil).AssertNoContent()

	client.WithToken(phone).GetJSON("/api/v1/me").AssertUnauthorized()
	client.WithToken(tablet).GetJSON("/api/v1/me").AssertOK()
}

func TestATokenRecordsWhenItWasLastUsed(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	token := issueToken(t, client, &user)

	client.WithToken(token).GetJSON("/api/v1/me").AssertOK()

	stored, err := model.Query[accounts.APIToken]().WhereEq("user_id", user.ID).First(client.Context())
	if err != nil {
		t.Fatal(err)
	}
	if stored.LastUsedAt == nil {
		t.Error("the token's last use wasn't recorded")
	}
}
