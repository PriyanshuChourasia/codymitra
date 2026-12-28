package accounts

import "go.laravel.com/routing"

// GuestRoutes are open to people who aren't logged in.
func GuestRoutes(route *routing.Router) {
	route.Post("/auth/register", Register)
	route.Post("/auth/login", Login)
}

func Routes(route *routing.Router) {
	route.Post("/auth/logout", Logout)
	route.Get("/me", Me)
}
