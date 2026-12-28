package weather

import "go.laravel.com/routing"

func Routes(route *routing.Router) {
	route.Get("/weather", Show)
}
