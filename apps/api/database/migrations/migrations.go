package migrations

import (
	"go.laravel.com/db"

	"app/modules/accounts"
	"app/modules/alarms"
	"app/modules/tasks"
)

var All = []db.Migration{
	{Name: "0001_01_01_000000_create_users_table", Run: createUsersTable},
	{Name: "0001_01_01_000001_create_sessions_table", Run: createSessionsTable},
	{Name: "0001_01_01_000002_create_cache_table", Run: createCacheTable},
	{Name: "0001_01_01_000003_create_jobs_table", Run: createJobsTable},
	{Name: "2026_12_27_100000_create_api_tokens_table", Run: accounts.CreateAPITokensTable},
	{Name: "2026_12_27_110000_create_alarms_table", Run: alarms.CreateTable},
	{Name: "2026_12_27_120000_create_tasks_table", Run: tasks.CreateTable},
}
