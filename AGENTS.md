# Agent Guidelines

## Repository Overview

This repository manages macOS dotfiles with chezmoi. `.chezmoiroot` sets `src/` as the chezmoi source directory, while repository-level files configure development tooling and CI.

Follow chezmoi's source-state conventions when changing files under `src/`. Use the existing nearby files as the guide for naming and organization.

When removing a file that has already been deployed, add its destination path to `src/.chezmoiremove` so chezmoi also removes the deployed file.

## Sources of Truth

- `README.md`: setup instructions
- `mise.toml`: tools, bootstrap configuration, and project tasks
- `hk.pkl`: linting, formatting, and git hooks
- `Brewfile`: Homebrew dependencies
- `.github/`: CI workflows and automation
- `goss.yaml` and `test/goss/`: applied-system validation
- `src/.chezmoiscripts/`: scripts run by chezmoi
- `src/.chezmoiexternal.toml.tmpl`: external files managed by chezmoi
- `src/.chezmoiignore`: deployment exclusions

Consult these files instead of copying version numbers, tool lists, or workflow details into documentation.

## Global Skills

When adding a global skill, support both Claude Code and Codex by default. For skills maintained in this repository, keep the shared definition in `src/dot_agents/skills/<name>/SKILL.md` and include it from `src/dot_claude/skills/<name>/SKILL.md.tmpl`. If a skill depends on a feature specific to one client, document that dependency.

## Development Workflow

Use the commands defined by the current project configuration:

- Use `mise` for tools, tasks, and bootstrap operations.
- Use `hk` for repository checks and automatic fixes.

Run the checks configured in `hk.pkl` after making changes.

Do not add or update tests when a change only adds or modifies configuration values. Do not add or update tests for logic changes of one to a few lines. For larger logic changes, add or update tests when they would help catch regressions.

Keep goss validation focused on behavior rather than simple file placement. For each `.chezmoiexternal` entry, check only one primary file to confirm deployment.

### Applying chezmoi changes

Use `chezmoi diff` to review deployment changes before applying them. Check what any affected `modify_` and `run_` scripts do.

Get the user's permission before running `chezmoi apply` if restoring the previous source state and applying it again would leave any changes in place or fail to recover the previous destination state. The same rule applies to commands that invoke `chezmoi apply`, such as `mise bootstrap`.

Examples that require permission include adding a destination file that would remain after reverting the source change, deleting an unmanaged file, and using a `modify_` script to add, change, or remove settings when those effects would persist after restoring the previous source state and reapplying.
