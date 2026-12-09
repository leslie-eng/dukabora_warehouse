# Duka Bora warehouse lab -- run `make help`.
SHELL := /bin/bash
ENV   := scripts/env.sh
WENV  := scripts/env.sh --warehouse
DT    ?= 2026-01-01
FROM  ?= 2026-01-01
TO    ?= 2026-01-31
SOURCES ?= pos,crm,erp,inv   # add ecom in stage 8
STAGE ?= 0
M     ?=
TF    := $(shell command -v terraform >/dev/null 2>&1 && echo terraform || (command -v tofu >/dev/null 2>&1 && echo tofu || echo terraform))

.DEFAULT_GOAL := help
.PHONY: help setup up down logs doctor tf-bootstrap tf-init tf-plan tf-apply tf-destroy generate land load ingest \
        reset-bronze dbt-seed dbt-run dbt-build dbt-test dbt-docs governance check sql test clean

help: ## list the targets
	@grep -hE '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*## "}{printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

## ---- stage 0: set up -------------------------------------------------------------------------
setup: ## create .venv, install dependencies, copy .env.example to .env
	python3 -m venv .venv
	.venv/bin/pip install --quiet --upgrade pip
	.venv/bin/pip install --quiet -r requirements-dev.txt
	@test -f .env || (cp .env.example .env && echo "created .env -- review it")
	@echo "next: make up && make doctor"

up: ## start Floci (local AWS)
	docker compose up -d floci
	@echo "Floci is starting on :4566 -- run 'make doctor' in a few seconds"

down: ## stop Floci (data persists in a Docker volume)
	docker compose down

logs: ## follow Floci's logs
	docker compose logs -f floci

doctor: ## check tools, .env, Floci, lake and warehouse
	@$(ENV) python scripts/doctor.py --wait 30

## ---- stage 1 + 3: Terraform ------------------------------------------------------------------
tf-bootstrap: ## create the remote-state bucket and lock table (local state, once)
	@$(ENV) $(TF) -chdir=infra/bootstrap init -input=false
	@$(ENV) $(TF) -chdir=infra/bootstrap apply -auto-approve -input=false

tf-init: ## terraform init (infra/)
	@$(ENV) $(TF) -chdir=infra init -input=false

tf-plan: ## terraform plan -- READ IT before applying
	@$(ENV) $(TF) -chdir=infra plan -input=false

tf-apply: ## terraform apply (asks for confirmation)
	@$(ENV) $(TF) -chdir=infra apply -input=false

tf-destroy: ## terraform destroy (asks for confirmation)
	@$(ENV) $(TF) -chdir=infra destroy -input=false

## ---- stage 2 + 3: data in ---------------------------------------------------------------------
generate: ## create the synthetic Duka Bora extracts in data/extracts (deterministic)
	@$(ENV) python -m src.generator.generate --out data/extracts

land: ## upload one ingest date to the lake:   make land DT=2026-01-01
	@$(ENV) python -m src.ingest.upload_raw --dt $(DT) --sources $(SOURCES)

load: ## load one ingest date into Bronze:    make load DT=2026-01-01
	@$(WENV) python -m src.load.load_raw --dt $(DT) --sources $(SOURCES)

ingest: ## land + load a range:               make ingest FROM=2026-01-01 TO=2026-01-31
	@$(WENV) python scripts/run_range.py --from $(FROM) --to $(TO) --what both --sources $(SOURCES)

reset-bronze: ## DROP the bronze schema (asks first) -- use after a bad load
	@read -p "Drop schema bronze (all raw copies in the warehouse)? [y/N] " a; [ "$$a" = "y" ] && $(WENV) python scripts/sql.py "drop schema if exists bronze cascade" || echo "cancelled"

## ---- stage 4+: dbt ----------------------------------------------------------------------------
dbt-seed: ## load seed tables
	@scripts/dbt.sh seed

dbt-run: ## run models:   make dbt-run M=dim_product   (M empty = all)
	@scripts/dbt.sh run $(if $(M),--select $(M),)

dbt-build: ## run + test everything except stage 9's governance test (red acceptance tests on unfinished exercises are expected)
	@scripts/dbt.sh seed && scripts/dbt.sh build --exclude tag:governance

dbt-test: ## run tests only:   make dbt-test M=tag:stage5
	@scripts/dbt.sh test $(if $(M),--select $(M),)

dbt-docs: ## generate and serve dbt docs on :8080
	@scripts/dbt.sh docs generate && scripts/dbt.sh docs serve --port 8080

governance: ## apply warehouse/governance.sql, then run its acceptance test (stage 9).  Re-run after every dbt build: dbt recreates tables and grants are lost
	@$(WENV) python scripts/run_sql_file.py warehouse/governance.sql && scripts/dbt.sh test --select tag:governance

## ---- feedback ---------------------------------------------------------------------------------
check: ## check your work for a stage:   make check STAGE=5
	@$(WENV) python scripts/check_stage.py $(STAGE)

sql: ## run a query:   make sql Q="select count(*) from gold.fact_sales"
	@$(WENV) python scripts/sql.py "$(Q)"

test: ## unit tests of the generator
	@$(ENV) python -m pytest -q

clean: ## remove generated data and dbt artefacts (keeps your code)
	rm -rf data dbt/target dbt/logs .pytest_cache
