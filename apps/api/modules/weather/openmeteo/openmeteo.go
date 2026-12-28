// Package openmeteo reports the current weather from Open-Meteo.
package openmeteo

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"math"
	"strconv"
	"time"

	laravel "go.laravel.com"
	"go.laravel.com/cache"
	"go.laravel.com/crypt"
	"go.laravel.com/date"
	"go.laravel.com/httpclient"
)

const (
	freshFor  = 15 * time.Minute
	usableFor = 3 * time.Hour
)

// ErrUnavailable means the provider failed and no recent report is cached.
var ErrUnavailable = errors.New("the weather service is unavailable")

type Condition string

const (
	Clear        Condition = "clear"
	PartlyCloudy Condition = "partly_cloudy"
	Cloudy       Condition = "cloudy"
	Fog          Condition = "fog"
	Rain         Condition = "rain"
	Snow         Condition = "snow"
	Thunderstorm Condition = "thunderstorm"
)

type Report struct {
	TemperatureC int       `json:"temperature_c"`
	FeelsLikeC   int       `json:"feels_like_c"`
	HighC        int       `json:"high_c"`
	LowC         int       `json:"low_c"`
	Condition    Condition `json:"condition"`
	IsDay        bool      `json:"is_day"`
	UpdatedAt    time.Time `json:"updated_at"`
}

type Service struct {
	HTTP *httpclient.Client
}

func New(baseURL string) Service {
	return Service{HTTP: httpclient.BaseURL(baseURL).
		Timeout(5 * time.Second).
		AcceptJSON()}
}

// Current returns the weather near a location, or [ErrUnavailable]. When the
// provider fails, it falls back to a report up to three hours old.
func (s Service) Current(ctx context.Context, latitude, longitude float64) (Report, error) {
	latitude, longitude = round(latitude), round(longitude)

	key, err := cacheKey(ctx, latitude, longitude)
	if err != nil {
		return Report{}, err
	}

	cached, found, err := cache.Get[Report](ctx, key)
	if err != nil {
		return Report{}, err
	}
	if found && date.Now(ctx).Sub(cached.UpdatedAt) < freshFor {
		return cached, nil
	}

	report, err := s.fetch(ctx, latitude, longitude)
	if err != nil {
		laravel.Report(ctx, fmt.Errorf("fetching the weather: %w", err))
		if found {
			return cached, nil
		}

		return Report{}, ErrUnavailable
	}

	return report, cache.Put(ctx, key, report, usableFor)
}

type forecast struct {
	Current struct {
		Temperature *float64 `json:"temperature_2m"`
		FeelsLike   *float64 `json:"apparent_temperature"`
		IsDay       *int     `json:"is_day"`
		WeatherCode *int     `json:"weather_code"`
	} `json:"current"`
	Daily struct {
		High []*float64 `json:"temperature_2m_max"`
		Low  []*float64 `json:"temperature_2m_min"`
	} `json:"daily"`
}

func (s Service) fetch(ctx context.Context, latitude, longitude float64) (Report, error) {
	response, err := s.HTTP.
		QueryParam("latitude", degrees(latitude)).
		QueryParam("longitude", degrees(longitude)).
		QueryParam("current", "temperature_2m,apparent_temperature,is_day,weather_code").
		QueryParam("daily", "temperature_2m_max,temperature_2m_min").
		QueryParam("timezone", "auto").
		QueryParam("forecast_days", "1").
		Get(ctx, "/v1/forecast")
	if err != nil {
		return Report{}, err
	}

	// The client's own status and decoding errors quote the body, which holds the user's location...
	if !response.Successful() {
		return Report{}, fmt.Errorf("the provider returned status %d", response.Status)
	}
	body, err := response.JSON[forecast]()
	if err != nil {
		return Report{}, errors.New("the provider returned an unreadable response")
	}

	return body.report(date.Now(ctx))
}

func (f forecast) report(at time.Time) (Report, error) {
	now, day := f.Current, f.Daily
	if now.Temperature == nil || now.FeelsLike == nil || now.IsDay == nil || now.WeatherCode == nil ||
		len(day.High) == 0 || day.High[0] == nil || len(day.Low) == 0 || day.Low[0] == nil {
		return Report{}, errors.New("the provider returned an incomplete response")
	}

	condition, err := conditionOf(*now.WeatherCode)
	if err != nil {
		return Report{}, err
	}

	return Report{
		TemperatureC: int(math.Round(*now.Temperature)),
		FeelsLikeC:   int(math.Round(*now.FeelsLike)),
		HighC:        int(math.Round(*day.High[0])),
		LowC:         int(math.Round(*day.Low[0])),
		Condition:    condition,
		IsDay:        *now.IsDay == 1,
		UpdatedAt:    at.UTC().Truncate(time.Second),
	}, nil
}

// conditionOf groups the WMO weather codes that Open-Meteo documents.
func conditionOf(code int) (Condition, error) {
	switch code {
	case 0, 1:
		return Clear, nil
	case 2:
		return PartlyCloudy, nil
	case 3:
		return Cloudy, nil
	case 45, 48:
		return Fog, nil
	case 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82:
		return Rain, nil
	case 71, 73, 75, 77, 85, 86:
		return Snow, nil
	case 95, 96, 97, 99:
		return Thunderstorm, nil
	default:
		return "", fmt.Errorf("the provider returned the unknown weather code %d", code)
	}
}

// cacheKey hides the location, because the cache logs its keys at the debug level.
func cacheKey(ctx context.Context, latitude, longitude float64) (string, error) {
	encrypter, err := crypt.From(ctx)
	if err != nil {
		return "", err
	}

	mac := hmac.New(sha256.New, encrypter.Keys()[0])
	mac.Write([]byte(degrees(latitude) + "," + degrees(longitude)))

	return "weather:" + hex.EncodeToString(mac.Sum(nil)), nil
}

func round(coordinate float64) float64 {
	return math.Round(coordinate*100)/100 + 0 // Turns -0 into 0...
}

func degrees(coordinate float64) string {
	return strconv.FormatFloat(coordinate, 'f', 2, 64)
}
