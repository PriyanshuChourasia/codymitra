package feature_test

import (
	"testing"
	"time"

	laravel "go.laravel.com"
	"go.laravel.com/laraveltest"
	"go.laravel.com/webtest"

	"app/database/factories"
	"app/models"
	"app/modules/accounts"
	"app/tests"
)

func TestTheAPIReportsLaravelsVersion(t *testing.T) {
	client := tests.New(t)

	client.GetJSON("/api/version").AssertOK().AssertJSON(map[string]string{"laravel": laravel.Version})
}

func TestProtectedEndpointsNeedAValidToken(t *testing.T) {
	client := tests.New(t)
	user := client.Create(factories.User)
	token := issueToken(t, client, &user)
	client.WithToken(token).GetJSON("/api/v1/me").AssertOK()

	client.Travel(accounts.APITokenLifetime + time.Second)

	for _, endpoint := range [][2]string{
		{"POST", "/auth/logout"},
		{"GET", "/me"},
		{"GET", "/weather?latitude=12.97&longitude=77.59"},
		{"GET", "/alarms"},
		{"POST", "/alarms"},
		{"PUT", "/alarms/" + tests.NewID},
		{"DELETE", "/alarms/" + tests.NewID},
		{"GET", "/tasks"},
		{"POST", "/tasks"},
		{"PUT", "/tasks/" + tests.NewID},
		{"DELETE", "/tasks/" + tests.NewID},
	} {
		t.Run(endpoint[0]+" "+endpoint[1], func(t *testing.T) {
			for _, sender := range []*laraveltest.Client{client, client.WithToken("unknown"), client.WithToken(token)} {
				sendJSON(sender, endpoint[0], "/api/v1"+endpoint[1]).AssertUnauthorized().AssertJSONPath("message", "Unauthenticated.")
			}
		})
	}
}

func sendJSON(client *laraveltest.Client, method, url string) *webtest.Response {
	switch method {
	case "POST":
		return client.PostJSON(url, nil)
	case "PUT":
		return client.PutJSON(url, nil)
	case "DELETE":
		return client.DeleteJSON(url, nil)
	default:
		return client.GetJSON(url)
	}
}

func TestLoginAndRegistrationShareALimitForEachAddress(t *testing.T) {
	client := tests.New(t)

	for range 5 {
		client.PostJSON("/api/v1/auth/login", nil).AssertUnprocessable()
	}

	client.PostJSON("/api/v1/auth/login", nil).AssertTooManyRequests()
	client.PostJSON("/api/v1/auth/register", nil).AssertTooManyRequests()
	client.WithIP("203.0.113.7").PostJSON("/api/v1/auth/login", nil).AssertUnprocessable()
}

func TestOtherEndpointsAreLimitedForEachUser(t *testing.T) {
	client := tests.New(t)
	user, other := client.Create(factories.User), client.Create(factories.User)
	token, otherToken := issueToken(t, client, &user), issueToken(t, client, &other)

	for range 60 {
		client.WithToken(token).GetJSON("/api/v1/me").AssertOK()
	}

	client.WithToken(token).GetJSON("/api/v1/me").AssertTooManyRequests()
	client.WithToken(otherToken).GetJSON("/api/v1/me").AssertOK()
}

func issueToken(t *testing.T, client *laraveltest.Client, user *models.User) string {
	t.Helper()

	token, err := accounts.IssueToken(client.Context(), user, "Pixel 9")
	if err != nil {
		t.Fatal(err)
	}

	return token
}
