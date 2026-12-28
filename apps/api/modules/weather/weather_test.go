package weather_test

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"go.laravel.com/httpclienttest"
	"go.laravel.com/laraveltest"

	"app/database/factories"
	"app/modules/weather/openmeteo"
	"app/services"
	"app/tests"
)

const weatherURL = "/api/v1/weather?latitude=12.97&longitude=77.59"

func forecast(temperature float64, code int) httpclienttest.Response {
	return httpclienttest.JSON(map[string]any{
		"latitude":  12.97,
		"longitude": 77.59,
		"current": map[string]any{
			"time": "2026-12-27T14:00", "interval": 900,
			"temperature_2m": temperature, "apparent_temperature": 27.5, "is_day": 1, "weather_code": code,
		},
		"daily": map[string]any{
			"time": []string{"2026-12-27"}, "temperature_2m_max": []float64{29.4}, "temperature_2m_min": []float64{18.6},
		},
	})
}

func weatherClient(t *testing.T) *laraveltest.Client {
	client := tests.New(t)
	user := client.Create(factories.User)

	return client.ActingAs(&user)
}

func TestTheCurrentWeatherIsReported(t *testing.T) {
	client := weatherClient(t)
	provider := httpclienttest.New(client).Respond("api.open-meteo.com/v1/forecast*", forecast(25.6, 2)).PreventStrayRequests()
	client.TravelTo(time.Date(2026, 12, 27, 8, 30, 0, 0, time.UTC))

	client.GetJSON("/api/v1/weather?latitude=12.9716&longitude=77.5946").AssertOK().AssertExactJSON(map[string]any{
		"data": map[string]any{
			"temperature_c": 26,
			"feels_like_c":  28,
			"high_c":        29,
			"low_c":         19,
			"condition":     "partly_cloudy",
			"is_day":        true,
			"updated_at":    "2026-12-27T08:30:00Z",
		},
	})

	provider.AssertSent(func(req *httpclienttest.Request) bool {
		return strings.Contains(req.URL, "latitude=12.97&longitude=77.59&")
	})
}

func TestWeatherCodesBecomeConditions(t *testing.T) {
	for code, condition := range map[int]openmeteo.Condition{
		0: openmeteo.Clear, 1: openmeteo.Clear, 2: openmeteo.PartlyCloudy, 3: openmeteo.Cloudy, 45: openmeteo.Fog,
		53: openmeteo.Rain, 66: openmeteo.Rain, 81: openmeteo.Rain, 75: openmeteo.Snow, 85: openmeteo.Snow, 95: openmeteo.Thunderstorm,
	} {
		client := weatherClient(t)
		httpclienttest.New(client).Respond("api.open-meteo.com/*", forecast(20, code))

		client.GetJSON(weatherURL).AssertOK().AssertJSONPath("data.condition", string(condition))
	}
}

func TestWeatherNeedsValidCoordinates(t *testing.T) {
	client := weatherClient(t)
	provider := httpclienttest.New(client)

	for query, field := range map[string]string{
		"longitude=77.59":               "latitude",
		"latitude=12.97":                "longitude",
		"latitude=90.1&longitude=77.59": "latitude",
		"latitude=1&longitude=-180.1":   "longitude",
		"latitude=north&longitude=1":    "latitude",
		"latitude=NaN&longitude=1":      "latitude",
		"latitude=1&longitude=Inf":      "longitude",
	} {
		client.GetJSON("/api/v1/weather?" + query).AssertUnprocessable().AssertInvalid(field)
	}

	provider.AssertNothingSent()
}

func TestWeatherAcceptsTheEquatorAndPrimeMeridian(t *testing.T) {
	client := weatherClient(t)
	provider := httpclienttest.New(client).Respond("api.open-meteo.com/*", forecast(20, 0))

	client.GetJSON("/api/v1/weather?latitude=0&longitude=0").AssertOK()
	client.GetJSON("/api/v1/weather?latitude=-0.001&longitude=0.004").AssertOK()

	provider.AssertSentCount(1)
}

func TestWeatherIsCachedForFifteenMinutes(t *testing.T) {
	client := weatherClient(t)
	provider := httpclienttest.New(client).Respond("api.open-meteo.com/*",
		httpclienttest.NewSequence(forecast(20, 0), forecast(21, 0), forecast(22, 0)))

	client.GetJSON(weatherURL).AssertJSONPath("data.temperature_c", 20)
	client.Travel(14 * time.Minute)
	client.GetJSON("/api/v1/weather?latitude=12.9749&longitude=77.5901").AssertJSONPath("data.temperature_c", 20)
	provider.AssertSentCount(1)

	client.Travel(2 * time.Minute)
	client.GetJSON(weatherURL).AssertJSONPath("data.temperature_c", 21)
	client.GetJSON("/api/v1/weather?latitude=13.97&longitude=77.59").AssertJSONPath("data.temperature_c", 22)
}

func TestWeatherFallsBackToTheLastReportForThreeHours(t *testing.T) {
	client := weatherClient(t)
	httpclienttest.New(client).Respond("api.open-meteo.com/*",
		httpclienttest.NewSequence(forecast(20, 0)).WhenEmpty(httpclienttest.Status(500)))
	first := client.GetJSON(weatherURL).AssertOK()

	client.Travel(2*time.Hour + 59*time.Minute)
	client.GetJSON(weatherURL).AssertOK().AssertExactJSON(first.JSON[map[string]any]())

	client.Travel(2 * time.Minute)
	client.GetJSON(weatherURL).AssertStatus(http.StatusBadGateway).
		AssertJSON(map[string]string{"message": "The weather service is unavailable."})
}

func TestWeatherFailsWithoutAUsableResponse(t *testing.T) {
	for name, answer := range map[string]httpclienttest.Answer{
		"no connection":       httpclienttest.FailedConnection(),
		"rate limited":        httpclienttest.JSON(map[string]any{"error": true, "reason": "at 12.97"}).WithStatus(429),
		"unreadable response": httpclienttest.Text(`{"latitude":12.97,`),
		"incomplete response": httpclienttest.JSON(map[string]any{"latitude": 12.97}),
		"unknown code":        forecast(20, 1000),
	} {
		t.Run(name, func(t *testing.T) {
			client := weatherClient(t)
			httpclienttest.New(client).Respond("api.open-meteo.com/*", answer)

			response := client.GetJSON(weatherURL).AssertStatus(http.StatusBadGateway)

			if len(response.Reported) == 0 {
				t.Error("the failure wasn't reported")
			}
			for _, err := range response.Reported {
				if strings.Contains(err.Error(), "12.97") {
					t.Errorf("the reported error holds the user's location: %v", err)
				}
			}
		})
	}
}

func TestWeatherStopsWaitingForASlowProvider(t *testing.T) {
	stop := make(chan struct{})
	server := httptest.NewServer(http.HandlerFunc(func(http.ResponseWriter, *http.Request) { <-stop }))
	t.Cleanup(server.Close)
	t.Cleanup(func() { close(stop) })

	client := weatherClient(t)
	httpclienttest.New(client).PreventStrayRequests().AllowStrayRequests(server.URL + "/*")
	slow := openmeteo.New(server.URL)
	slow.HTTP = slow.HTTP.Timeout(20 * time.Millisecond)
	services.From(client.Context()).Weather = slow

	client.GetJSON(weatherURL).AssertStatus(http.StatusBadGateway)
}
