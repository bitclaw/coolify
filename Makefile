# ============================================================================
# Coolify Local Development - Quick Start
# ============================================================================
#
# First-time setup:
#   1. make env.setup              # copies .env.development.example -> .env
#
#   2. Edit .env:
#      - WSL2/Docker CE: change DB_HOST=host.docker.internal -> DB_HOST=postgres
#        (host.docker.internal doesn't resolve correctly on WSL2 without Docker Desktop)
#      - If ports 5432/1025 conflict, add to .env:
#        FORWARD_DB_PORT=5433
#        FORWARD_MAILPIT_PORT=1026
#        FORWARD_MAILPIT_DASHBOARD_PORT=8026
#
#   3. make build                  # builds all dev containers
#   4. make up                     # starts all services (foreground)
#      OR make up.d                # starts all services (background)
#   5. make key.generate           # generates Laravel APP_KEY in .env
#   6. make migrate.fresh          # creates DB tables + seeds test data
#
# App runs at:        http://localhost:8000
# Login:              test@example.com / password
# Horizon:            http://localhost:8000/horizon
# Mailpit:            http://localhost:8025
# Telescope:          http://localhost:8000/telescope (set TELESCOPE_ENABLED=true in .env)
# MinIO Console:      http://localhost:9001 (minioadmin/minioadmin)
#
# Day-to-day:
#   make up.d                      # start in background
#   make logs.app                  # tail app logs
#   make sh                        # shell into app container
#   make tinker                    # Laravel REPL
#   make migrate                   # run pending migrations
#   make test                      # run test suite
#   make artisan cmd="make:model"  # any artisan command
#   make routes                    # list all routes
#   make sh.postgres               # psql into dev database
#   make sh.redis                  # redis-cli
#   make pint                      # run Laravel Pint (code style)
#   make stop                      # stop everything
#   make reset                     # nuclear: remove containers + volumes
#
# ============================================================================

DC = docker compose -f docker-compose.yml -f docker-compose.dev.yml
EXEC = docker exec -it coolify
APP = $(EXEC) php artisan

env.setup:
	cp .env.development.example .env

key.generate:
	$(APP) key:generate

build:
	$(DC) build

up:
	$(DC) up

up.d:
	$(DC) up -d

stop:
	$(DC) down

restart:
	$(DC) down && $(DC) up -d

logs:
	$(DC) logs -f

logs.app:
	$(DC) logs -f coolify

ps:
	$(DC) ps

# Laravel commands
artisan:
	$(APP) $(cmd)

migrate:
	$(APP) migrate

migrate.fresh:
	$(APP) migrate:fresh --seed

migrate.rollback:
	$(APP) migrate:rollback

migrate.status:
	$(APP) migrate:status

seed:
	$(APP) db:seed

tinker:
	$(APP) tinker

routes:
	$(APP) route:list

routes.api:
	$(APP) route:list --path=api

cache.clear:
	$(APP) cache:clear && $(APP) config:clear && $(APP) route:clear && $(APP) view:clear

horizon:
	$(APP) horizon

queue.work:
	$(APP) queue:work

# Code quality
test:
	$(EXEC) php artisan test

test.filter:
	$(EXEC) php artisan test --filter=$(filter)

pint:
	$(EXEC) ./vendor/bin/pint

pint.check:
	$(EXEC) ./vendor/bin/pint --test

# Shell access
sh:
	$(EXEC) bash

sh.postgres:
	docker exec -it coolify-db psql -U coolify -d coolify

sh.redis:
	docker exec -it coolify-redis redis-cli

# Database
db.backup:
	docker exec coolify-db pg_dump -U coolify coolify > backup_$$(date +%Y%m%d_%H%M%S).sql

# Useful for exploring the codebase
models:
	$(APP) model:show $(model)

# Reset everything
reset:
	$(DC) down -v
	docker rm -f coolify coolify-db coolify-redis coolify-realtime coolify-testing-host coolify-minio coolify-vite-1 coolify-mail 2>/dev/null || true
	docker volume rm coolify_dev_backups_data coolify_dev_postgres_data coolify_dev_redis_data coolify_dev_coolify_data coolify_dev_minio_data 2>/dev/null || true

reset.full: reset
	docker image prune -a
	$(DC) up -d
	sleep 10
	$(APP) migrate:fresh --seed
