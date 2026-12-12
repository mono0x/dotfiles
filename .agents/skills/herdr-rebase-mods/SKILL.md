---
name: herdr-rebase-mods
description: Rebase this repository's modified Herdr mods and layouts on the shipped mods and layouts of the installed Herdr version (herdr-app --version), reapplying the local changes. Use when asked to bring the modified Herdr mods or layouts up to date with a new Herdr release.
---

# Rebase modified Herdr mods and layouts

Some mods and layouts under `src/dot_config/herdr-app/` are clones of the ones Herdr ships, with local changes:

- A mod clone is a folder in `mods/`. Its `mod.json` records its origin in `cloned_from` (`{ "name": ..., "version": ... }`), and its `README.md` lists its changes from the shipped mod.
- A layout clone is a JSON file in `layouts/`. Its root records its origin in `cloned_from`. A layout has no README: its changes are the edits in the file's Git history since the commit that cloned it, typically `"mod"` entries that point at mod clones.

This skill brings both up to the installed Herdr version. A layout and the mods it uses depend on each other, so handle them together.

## Find the clones and the shipped files

1. Get the installed version with `herdr-app --version`. Herdr writes its shipped mods to `~/.config/herdr-app/mods/<name>/` and its shipped layouts to `~/.config/herdr-app/layouts/<name>.json` when that version runs. If `last_run` in `~/.config/herdr-app/update-notes.json` is not the installed version, ask the user to start Herdr once before continuing.
2. List the clones: search `src/dot_config/herdr-app/mods/` and `src/dot_config/herdr-app/layouts/` for `cloned_from`. Clones whose version already matches need no work. Mods and layouts without `cloned_from`, such as `my-picker`, are the user's own and are out of scope.
3. Read the changelog in `~/.config/herdr-app/update-notes-cache.md` for the versions between each clone's version and the installed one. Layout and mod author notes there often explain why shipped files changed.

Herdr keeps no copy of older shipped files, so the original a clone started from is not available. Work from the clone, its README or Git history (`git log -p --follow -- <file>`), and the current shipped files.

## Decide what each clone needs

### Layouts

Diff each layout clone against its shipped layout: `diff -u ~/.config/herdr-app/layouts/<name>.json src/dot_config/herdr-app/layouts/<clone>.json`.

- Assign each difference either to a local change (from the Git history) or to an upstream change. If only the local changes and `cloned_from` differ, the shipped layout has not changed: update only the recorded version (see below).
- List the mods the shipped layout uses (`grep '"mod"'`), and compare them with the ones the clone replaces. If the shipped layout now draws a part with a different mod than the one a mod clone came from, that mod clone no longer applies: its changes must be ported to a clone of the new mod. This can be a large rewrite. Explain the situation to the user and ask how to proceed before porting.

### Mods

Diff each mod clone against its shipped mod, for example `diff -u ~/.config/herdr-app/mods/<name>/main.js src/dot_config/herdr-app/mods/<clone>/main.js`, and compare every file the shipped folder contains (`mod.json`, assets, extra modules). Ignore `gpui-kit.d.ts` and `jsconfig.json`, which `herdr-app check` generates.

Assign each hunk either to a local change described in the README and the code comments, or to an upstream change. When every hunk is a local change, the shipped mod has not changed: update only the recorded version.

## Rebase a layout

1. Copy the shipped layout JSON over the clone, and add `cloned_from` right after `id`. Keep the clone's file name, which `shared.json` stores as the selected layout.
2. Reapply the local changes from the Git history. For `"mod"` entries, point each one at the mod clone that replaces the shipped mod there, including the new mod clones a port created.
3. Diff the result against the shipped layout again and confirm that only `cloned_from` and the local changes differ.

## Rebase a mod

1. Copy the current shipped files into the clone's folder.
2. Reapply each local change listed in the README, following the structure of the new shipped code instead of restoring the old code. If upstream already covers a change, or a change no longer fits, drop it and tell the user.
3. Rename what refers to the shipped mod by name so that it opens the clone: `openOverlay({ mod: ... })` calls of the mod itself and `mods/<name>/` paths to assets the clone carries. Paths to assets of other shipped mods, such as `mods/workspace-chrome/`, stay as they are.

`session.js` is shared by several mods, and its copies must stay identical. Check with `md5 src/dot_config/herdr-app/mods/*/session.js`.

## Record the new base

- Set `cloned_from.version` in every rebased layout and mod to the installed version, and for mods also the version in the README's first sentence and in the header comment of each modified file.
- When a mod clone is replaced by one with a different name, delete the old folder, add its destination path (`.config/herdr-app/mods/<old>`) to `src/.chezmoiremove`, and update references to it elsewhere in the repository (search for the old name, including `layouts/`, `test/` and `src/dot_agents/hooks/`). Write a README for the new clone that names its origin and lists its changes.

## Verify

- Run `herdr-app check src/dot_config/herdr-app/mods/<clone>` for every changed mod. It hangs inside the Bash sandbox, so run it outside the sandbox with a timeout, for example `timeout 60 herdr-app check ...`.
- Confirm that every `"mod"` entry in the rebased layouts names a mod that exists in `src/dot_config/herdr-app/mods/` or among the shipped mods.
- Run `mise exec -- hk check`.
- Run `chezmoi status` and `chezmoi diff` outside the sandbox, because mise cannot read its configuration inside it. Adding or deleting a mod folder needs the user's permission before `chezmoi apply`, as `AGENTS.md` describes.
- After applying, run `herdr-app status` and confirm that `layout` is the rebased layout and `errors` is empty, then ask the user to check the changed parts in the Herdr window.

Report which layouts and mods changed, which upstream changes were taken in, and any local change that was dropped or ported to another mod. Commit only when requested.
