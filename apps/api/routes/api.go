package routes

import (
	laravel "go.laravel.com"
	"go.laravel.com/auth"
	"go.laravel.com/config"
	"go.laravel.com/middleware"
	"go.laravel.com/routing"
	"go.laravel.com/web"

	"app/modules/accounts"
	"app/modules/alarms"
	"app/modules/tasks"
	"app/modules/weather"
)

func API(route *routing.Router, cfg *config.Config) {
	route.Get("/version", version)

	route.Prefix("/v1").Group(func(route *routing.Router) {
		route.Middleware(middleware.ThrottlePerMinute(5).WithBucket("auth")).
			Group(accounts.GuestRoutes)

		route.Middleware(auth.Via(accounts.Authenticate), middleware.ThrottlePerMinute(60).WithBucket("api")).
			Group(func(route *routing.Router) {
				accounts.Routes(route)
				weather.Routes(route)
				alarms.Routes(route)
				tasks.Routes(route)
			})
	})
}

func version(*web.Request) *web.Response {
	return web.JSON(map[string]string{"laravel": laravel.Version})
}
