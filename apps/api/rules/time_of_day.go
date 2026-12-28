package rules

import "go.laravel.com/validation/rule"

// TimeOfDay accepts a 24-hour time as HH:MM.
var TimeOfDay = rule.Regex(`^([01][0-9]|2[0-3]):[0-5][0-9]$`).Message("The :attribute field must be a time like 06:30.")
