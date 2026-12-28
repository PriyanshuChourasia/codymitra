package services

import (
	"context"

	laravel "go.laravel.com"
	"go.laravel.com/config"

	"app/modules/weather/openmeteo"
)

type Services struct {
	Weather openmeteo.Service
}

func New(env *config.Env, app *laravel.App) Services {
	return Services{
		Weather: openmeteo.New(env.String("WEATHER_URL", "https://api.open-meteo.com")),
	}
}

func From(ctx context.Context) *Services {
	return laravel.ServicesOf[*Services](ctx)
}
