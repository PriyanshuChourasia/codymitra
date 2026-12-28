package alarms

import "go.laravel.com/routing"

func Routes(route *routing.Router) {
	route.Get("/alarms", Index)
	route.Post("/alarms", Store)
	route.Put("/alarms/{alarm}", Update)
	route.Delete("/alarms/{alarm}", Destroy)
}
