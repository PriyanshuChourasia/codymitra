# Prompt for the backend agent: Build the CodyMitra API

Build the API behind the CodyMitra home screen, which shows the current time, the weather, alarms and tasks. Work only in `../api`. The Flutter app already runs on dummy data shaped like the contract below, so do not change the contract without saying so.

Follow `.agents/backend.ts` and `../api/AGENTS.md`. Read the installed framework docs before using any framework feature. Laravel for Go is not Laravel PHP.

## What does not need a backend

- **Current time:** comes from the phone.
- **Ringing alarms and task reminders:** the phone schedules these, so they work offline. The API only stores them.

## Modules

Build in this order. Solve every error and pass all checks before starting the next module.

| #   | Module     | Purpose                                              |
| --- | ---------- | ---------------------------------------------------- |
| 1   | API basics | `/api/v1` routes, one JSON error format, rate limits |
| 2   | Accounts   | Register, log in, log out, current user              |
| 3   | Weather    | Fetch and cache weather from an outside service      |
| 4   | Alarms     | Store each user's alarms                             |
| 5   | Tasks      | Store each user's tasks and completion               |

## Rules for every endpoint

- JSON only, with `snake_case` names.
- One record: `{"data": {...}}`. A list: `{"data": [...]}`.
- Errors: `{"message": "...", "errors": {"field": ["..."]}}`. Include `errors` only for validation. If the framework already uses a consistent format, keep it and report the difference.
- Status codes: 200, 201 created, 204 deleted, 401 not logged in, 404 not found, 422 invalid input, 429 too many requests, 502 weather service failed.
- Every endpoint except register and login needs `Authorization: Bearer <token>`.
- Users can reach only their own records. Return 404 for another user's record.
- Dates are `YYYY-MM-DD` and times are `HH:MM` in 24-hour format. Both are the user's local values and are never converted to UTC. Timestamps such as `updated_at` are UTC in ISO 8601.

## 1. API basics

- Group the routes under `/api/v1`. Check how the framework prefixes API routes so the path is not doubled.
- Limit login and register to 5 requests a minute per IP address, and other endpoints to 60 a minute per user.

## 2. Accounts

| Method and path       | Request                                    | Response                              |
| --------------------- | ------------------------------------------ | ------------------------------------- |
| `POST /auth/register` | `name`, `email`, `password`, `device_name` | 201 with `token` and `user` in `data` |
| `POST /auth/login`    | `email`, `password`, `device_name`         | 200 with `token` and `user` in `data` |
| `POST /auth/logout`   | none                                       | 204, removes only the current token   |
| `GET /me`             | none                                       | The user                              |

- Use the existing `users` table. Passwords need at least 8 characters.
- Add an `api_tokens` table: user, device name, token hash (unique), last used, expiry and created time. One user can have several devices.
- Create long random tokens. Store only their SHA-256 hash and show the token once.
- Tokens expire after 90 days.
- Use the framework's request guard for bearer tokens. See "Stateless authentication" in `authentication.md`.
- Give the same login error for an unknown email and a wrong password.

## 3. Weather

`GET /weather?latitude=12.97&longitude=77.59`

```json
{
  "data": {
    "temperature_c": 26,
    "feels_like_c": 28,
    "high_c": 29,
    "low_c": 19,
    "condition": "partly_cloudy",
    "is_day": true,
    "updated_at": "2026-12-27T08:30:00Z"
  }
}
```

- `condition` is one of: `clear`, `partly_cloudy`, `cloudy`, `fog`, `rain`, `snow`, `thunderstorm`.
- Use Open-Meteo, which needs no API key for non-commercial use. Check its current terms and tell the user if a paid plan would be needed. Keep the provider's address in configuration.
- Validate the coordinates. Round them to 2 decimals, and cache each result for 15 minutes.
- Set a 5 second timeout. If the service fails, return the last result up to 3 hours old. If there is none, return 502.
- Do not store the user's location with their account or write it to logs.
- The response has no place name. The phone supplies it.

## 4. Alarms

| Method and path       | Action                               |
| --------------------- | ------------------------------------ |
| `GET /alarms`         | List, ordered by time                |
| `POST /alarms`        | Create                               |
| `PUT /alarms/{id}`    | Replace, including turning on or off |
| `DELETE /alarms/{id}` | Delete                               |

```json
{
  "id": "0199…",
  "time": "06:30",
  "label": "Wake up",
  "weekdays": [1, 2, 3, 4, 5],
  "enabled": true,
  "updated_at": "2026-12-27T08:30:00Z"
}
```

- `weekdays` uses 1 for Monday to 7 for Sunday, with no duplicates. An empty list means the alarm rings once.
- `label` is optional, up to 100 characters.

## 5. Tasks

| Method and path      | Action                        |
| -------------------- | ----------------------------- |
| `GET /tasks`         | List                          |
| `POST /tasks`        | Create                        |
| `PUT /tasks/{id}`    | Replace, including completion |
| `DELETE /tasks/{id}` | Delete                        |

```json
{
  "id": "0199…",
  "title": "Drink water",
  "details": "",
  "date": null,
  "reminder_time": "09:00",
  "repeat": "daily",
  "priority": "normal",
  "completed_on": "2026-12-27",
  "updated_at": "2026-12-27T08:30:00Z"
}
```

- `repeat` is `never` or `daily`. `priority` is `normal` or `high`.
- `title` is required, up to 200 characters. `details` is up to 5,000.
- `completed_on` is the user's local date, or null. The app treats a one-time task as done when it is set, and a daily task as done only when it is today. The server therefore needs no nightly reset.
- A one-time task with a reminder needs a date.

For alarms and tasks:

- The phone creates the `id` as a UUID, so repeating a failed request never creates a duplicate. If the same user sends an existing `id` to `POST`, return the stored record with 200. If the `id` belongs to someone else, return 422 without saying why.
- Add a foreign key to `users` and an index on `user_id`. Delete a user's records with the user.

## Not in this version

Email verification, password reset, social login, push notifications, sharing, live sync and an admin panel.

## Limits

- Do not edit the Flutter app.
- Ask before adding any dependency.
- Never read or print `.env`. Add new settings to `.env.example` with placeholder values.
- Add new migrations. Never edit existing ones, and never drop or reset a database without approval.
- Do not commit or push.

## Done when

- [ ] Every endpoint matches this contract
- [ ] Tests cover success, invalid input, missing and expired tokens, and another user's records
- [ ] Weather tests use a fake service and cover the cache, timeout and failure
- [ ] `../api/README.md` lists the endpoints and local setup steps
- [ ] `gofmt -l .` lists no files, and `go vet ./...` and `go test ./...` pass

Finish with the endpoints built, any difference from this contract, check results and anything not tested. Then list what the Flutter app needs to switch from dummy data to the API, including login screens and location permission.
