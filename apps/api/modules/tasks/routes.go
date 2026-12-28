package tasks

import "go.laravel.com/routing"

func Routes(route *routing.Router) {
	route.Get("/tasks", Index)
	route.Post("/tasks", Store)
	route.Put("/tasks/{task}", Update)
	route.Delete("/tasks/{task}", Destroy)
}
