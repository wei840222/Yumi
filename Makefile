.DEFAULT_GOAL := help
SHELL := /usr/bin/env bash

.PHONY: help build install restore doctor skills-restore skills-install skills-list handoff hygiene drift mcp test

# Keep the experimental restore interface stable. The native CLI owns all
# skill writes: project copies, shared global content and per-agent links.
SKILLS = DISABLE_TELEMETRY=1 npx --yes skills@1.7.6
EXTERNAL_SKILLS = $(shell node scripts/skills-state.mjs --names)
# Retired local copies may remain for existing home symlinks. The lock owns
# those names; they must not be installed again as local sources.
LOCAL_SKILLS = $(filter-out $(EXTERNAL_SKILLS),$(notdir $(patsubst %/,%,$(dir $(wildcard skills/*/SKILL.md)))))
CODEX_SKILL_EXCEPTIONS := handoff qmd

help: ## List targets
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | sed -E 's/:.*## /\t/' | column -t -s $$'\t'

build: ## Render dist/ from src/ with gomplate
	@scripts/build.sh

install: build ## Install prompts/agents only (use ARGS=--dry-run to preview)
	@scripts/install.sh $(ARGS)

doctor: ## Read-only health check of renders, skill hashes and shared links
	@scripts/doctor.sh $(ARGS)

skills-restore: ## Restore external project skills from the committed lock
	@node scripts/skills-state.mjs --names >/dev/null
	@$(SKILLS) experimental_install --frozen-lockfile --force

skills-install: skills-restore ## Install shared global skills and Claude links (copy platform exceptions)
	@test -n "$(EXTERNAL_SKILLS)" && test -n "$(LOCAL_SKILLS)"
	@if [ -n "$(filter-out $(CODEX_SKILL_EXCEPTIONS),$(EXTERNAL_SKILLS))" ]; then $(SKILLS) add ./.agents/skills --skill $(filter-out $(CODEX_SKILL_EXCEPTIONS),$(EXTERNAL_SKILLS)) -g -a codex claude-code -y; fi
	@if [ -n "$(filter $(CODEX_SKILL_EXCEPTIONS),$(EXTERNAL_SKILLS))" ]; then $(SKILLS) add ./.agents/skills --skill $(filter $(CODEX_SKILL_EXCEPTIONS),$(EXTERNAL_SKILLS)) -g -a claude-code --copy -y; fi
	@if [ -n "$(filter-out $(CODEX_SKILL_EXCEPTIONS),$(LOCAL_SKILLS))" ]; then $(SKILLS) add ./skills --skill $(filter-out $(CODEX_SKILL_EXCEPTIONS),$(LOCAL_SKILLS)) -g -a codex claude-code -y; fi
	@if [ -n "$(filter $(CODEX_SKILL_EXCEPTIONS),$(LOCAL_SKILLS))" ]; then $(SKILLS) add ./skills --skill $(filter $(CODEX_SKILL_EXCEPTIONS),$(LOCAL_SKILLS)) -g -a claude-code --copy -y; fi

skills-list: ## List global skills using the native CLI
	@$(SKILLS) list -g

restore: ## Put back what an install replaced: make restore B=~/.yumi-backup/install-<timestamp>
	@scripts/restore.sh $(B) $(ARGS)

handoff: ## Start claude or codex to finish settings (P=claude|codex; add ARGS=--print to preview)
	@scripts/handoff.sh $(P) $(ARGS)

hygiene: ## Scan tracked files and an example build for personal values
	@scripts/hygiene.sh

drift: ## Show how live settings differ from the templates (P=claude|codex|antigravity)
	@scripts/settings-drift.sh $(P)

mcp: ## Add missing codegraph, hindsight, and bifrost MCP servers on claude, codex, and agy
	@scripts/mcp-ensure.sh $(ARGS)

test: ## Run the script tests (temporary HOME)
	@scripts/test/run.sh
