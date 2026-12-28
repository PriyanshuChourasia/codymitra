package weather

import (
	"errors"
	"net/http"

	"go.laravel.com/validation"
	"go.laravel.com/validation/rule"
	"go.laravel.com/web"

	"app/modules/weather/openmeteo"
	"app/services"
)

type Location struct {
	Latitude  float64 `json:"latitude"`
	Longitude float64 `json:"longitude"`
}

func (l *Location) Rules() validation.Rules {
	return validation.For(l,
		rule.Field(&l.Latitude, rule.Required, rule.Between(-90, 90)),
		rule.Field(&l.Longitude, rule.Required, rule.Between(-180, 180)),
	)
}

func Show(r *web.Request) *web.Response {
	location, err := r.Query[Location]()
	if invalid, ok := errors.AsType[*web.InputError](err); ok {
		return web.InvalidErrors(invalid.Fields) // A bad query is a 400 by default...
	}
	if err != nil {
		return web.Fail(err)
	}

	report, err := services.From(r).Weather.Current(r, location.Latitude, location.Longitude)
	if errors.Is(err, openmeteo.ErrUnavailable) {
		return web.Abortf(http.StatusBadGateway, "The weather service is unavailable.")
	}
	if err != nil {
		return web.Fail(err)
	}

	return web.JSON(map[string]any{"data": report})
}
