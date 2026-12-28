# CodyMitra API

The API behind the CodyMitra app: accounts, weather, alarms and tasks. It is built with [Laravel for Go](https://laravel.com/go/docs) and PostgreSQL.

## Local setup

You need Go 1.27 and PostgreSQL. Run these commands in `apps/api`:

1. Create the settings file: `cp .env.example .env`
2. Set `DATABASE_URL` in `.env` to your PostgreSQL user and database, such as `postgres://<user>@127.0.0.1/codymitra`.
3. Create the database: `createdb codymitra`
4. Create the application key: `go run . key:generate`
5. Create the tables: `go run . migrate`
6. Start the server: `go run . serve`

The API is then at `http://localhost:8000/api/v1`.

If `laravel` on your machine is the PHP installer, keep using `go run .` for these commands.

### Checks

```sh
gofmt -l .
go vet ./...
go test ./...
```

Tests never touch the database in `DATABASE_URL`. They create copies beside it, such as `codymitra_test_1`, so the PostgreSQL user needs permission to create databases.

## Modules

Each feature has its own folder in `modules/`, holding its routes, handlers, model, migration and tests:

| Module | Purpose |
| --- | --- |
| `accounts` | Register, log in, log out, current user and API tokens |
| `weather` | The weather endpoint. `weather/openmeteo` fetches and caches the data |
| `alarms` | Each user's alarms |
| `tasks` | Each user's tasks and their completion |

To add a module, create its folder, call its `Routes` in `routes/api.go`, and add its migration to `database/migrations/migrations.go`. Run one module's tests with `go test ./modules/alarms`.

Shared code stays outside: `models/user.go` for the user, `rules/` for validation rules, and `routes/api.go` for the `/v1` prefix, login check and rate limits. Tests that cover several modules are in `tests/feature`.

## Endpoints

All paths start with `/api/v1`. Every endpoint except register and login needs `Authorization: Bearer <token>`.

| Method and path | Action | Success |
| --- | --- | --- |
| `POST /auth/register` | Create an account and log the device in | 201 |
| `POST /auth/login` | Log a device in | 200 |
| `POST /auth/logout` | Remove the current token | 204 |
| `GET /me` | The current user | 200 |
| `GET /weather?latitude=&longitude=` | The current weather | 200 |
| `GET /alarms` | List alarms by time | 200 |
| `POST /alarms` | Create an alarm | 201, or 200 if it already exists |
| `PUT /alarms/{id}` | Replace an alarm | 200 |
| `DELETE /alarms/{id}` | Delete an alarm | 204 |
| `GET /tasks` | List tasks, oldest first | 200 |
| `POST /tasks` | Create a task | 201, or 200 if it already exists |
| `PUT /tasks/{id}` | Replace a task, including its completion | 200 |
| `DELETE /tasks/{id}` | Delete a task | 204 |

- Register takes `name`, `email`, `password` and `device_name`. Login takes the last three. Both return `token` and `user`. A token lasts 90 days and is shown once.
- Alarms need `time`, `weekdays` and `enabled`. `label` is optional.
- Tasks need `title`, `repeat` and `priority`. An optional field left out of a `PUT` is cleared.
- The phone creates each `id` as a UUID, and sends it only when creating a record.
- Dates are `YYYY-MM-DD` and times are `HH:MM`, both in the user's local time. `updated_at` is in UTC.

### Responses

One record is `{"data": {...}}` and a list is `{"data": [...]}`. Errors are `{"message": "..."}`, with an `errors` object for invalid input.

| Status | Meaning |
| --- | --- |
| 400 | The body is not valid JSON |
| 401 | The token is missing, unknown or expired |
| 404 | The record doesn't exist or belongs to someone else |
| 422 | Invalid input, including a wrong email or password |
| 429 | Too many requests. `Retry-After` gives the wait in seconds |
| 502 | The weather service failed and no recent weather is stored |

Register and login share a limit of 5 requests a minute for each IP address. The other endpoints share 60 a minute for each user.

## Weather

Weather comes from [Open-Meteo](https://open-meteo.com), whose data is licensed under CC BY 4.0, so the app must credit it. The free service is for non-commercial use only: an app with ads or subscriptions needs a paid plan. `WEATHER_URL` sets the provider's address.

Coordinates are rounded to 2 decimals. They are not stored with the account or logged, but Open-Meteo receives them and may keep them in its own logs for 90 days.

## Production

- Set `APP_DEBUG=false`. Debug mode adds internal details to server errors.
- Behind a load balancer, set `m.Proxies` in `bootstrap/app.go`. Otherwise every visitor shares one login limit.
