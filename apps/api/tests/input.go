package tests

// NewID is an id that a phone might create for a new record.
const NewID = "0199d5a0-7c1e-7b7a-9f39-3a1c5d2e4f60"

// Missing removes a field from a request body, where nil would send null.
var Missing = struct{}{}

func With(body, changes map[string]any) map[string]any {
	for key, value := range changes {
		if value == Missing {
			delete(body, key)
		} else {
			body[key] = value
		}
	}

	return body
}
