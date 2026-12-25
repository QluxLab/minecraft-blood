# AGENTS.md

This file contains instructions for AI coding agents (Codex, Claude Code, Cursor, Copilot, Gemini CLI, Windsurf, Aider, and others) working in this repository. It is the canonical agent instruction file for this project.

This is a universal standards file. It requires no per-project customization to work. Project-specific commands, architecture, or stack notes may optionally be appended below the final section marker.

## Overview

This repository follows a shared set of coding and collaboration standards. Read this entire file before making changes. Rules in this file take precedence over general conventions unless explicitly overridden by project-specific notes at the bottom.

## Commands

Project-specific build, test, lint, and run commands should be added in an optional `## Project Commands` section appended below the marker at the end of this file. If no such section exists:
- Discover the build system from common files (`package.json`, `pyproject.toml`, `Cargo.toml`, `build.gradle*`, `Makefile`, `CmakeLists.txt`, `go.mod`, etc.).
- Use the scripts and commands defined in those configuration files; do not invent new flags or workflows.
- Run `build`, `test`, `lint` (or their closest equivalents) after making code changes and before finishing.

## Conventions

### General

1. **Match existing style.** When editing a file, follow the code style already present there. Do not reformat unrelated code in the same change.
2. **No commented-out code in merged work.** Delete dead code; rely on git history for retrieval.
3. **Self-contained comments.** Do not reference internal planning documents, spec section numbers, phases, or workstream IDs in code comments (e.g. "spec §7", "Phase 3", "B1", "item B9") — these are dangling pointers that do not exist in the repository. If a comment needs a reference, link to a real file in the repo (source, docs under `docs/`, test assets), or state the rule in prose.
4. **No silent errors.** Do not swallow exceptions. Wrap errors with context about the failed operation, or handle them explicitly.
5. **Clarity over cleverness.** Prefer simple, explicit, readable code over clever abstractions. Optimize for the next person reading the code.
6. **Pattern consistency.** Follow existing architectural patterns in the codebase. Do not introduce new patterns or dependencies without explicit direction from the user; if you believe a new pattern is warranted, propose it in the PR description.
7. **TODOs must be actionable.** `TODO` comments are acceptable only for in-progress work and must reference a tracking issue/PR number or be removed before merge.
8. **No new public functionality without tests.** Add appropriate tests for new public-facing code. Do not commit failing tests and do not skip tests without documenting the reason in the PR description.

### Filesystem

9. **Root-relative paths.** All file paths referenced in tool calls are relative to the repository root unless explicitly noted otherwise.
10. **Path traversal protection.** Validate all user-controlled or agent-controlled file paths against traversal attacks before performing filesystem operations.
11. **Generated files.** Do not manually edit build artifacts or generated files (e.g. `dist/`, `build/`, `*.gen.*`, lockfiles unless the user explicitly asks to update dependencies).

### Security

12. **No secrets in code.** Never commit API keys, credentials, tokens, or personal user data. Never log secrets. Use environment variables or a secrets manager.
13. **No security workarounds.** Do not suggest or commit code that disables certificate validation, weakens authentication, bypasses sandboxes, or otherwise works around security controls.

## Boundaries

The following items stay out of the repository entirely:
- **Planning documents, session notes, and drafts.** Keep them local (untracked, e.g. in a `plans/` directory or files named `PLAN.md` / `*-plan.md` covered by `.gitignore`), or in a private gist. Never commit them and never force-add ignored plans. If a plan is already tracked, remove it from the Git index with `git rm --cached` while preserving the local file. This rule applies to planning documents, not application source code or tests.

## Workflow

1. After making edits, run the relevant tests and linters before declaring work complete.
2. Do not commit unless explicitly asked — stage changes and provide a summary instead.
3. Update documentation and comments when changing behavior.
4. Do not modify dependency versions or add new dependencies without explicit direction.

## PoC field testing

Field-test solutions in `PoC/` before injecting them into the main codebase (`package.blood` + `src/`). Each experiment under `PoC/` is its own Blood package (see `PoC/README.md`), so an unproven idea never touches the port directly.

Inside `PoC/`:

- Vibecoding is fully allowed — fast, rough, throwaway code is the point.
- Requirements are not strict: the Conventions above (tests, style matching, documentation) are relaxed here.
- Code may be disposable; do not polish it into a reusable shape.

Only after a solution is proven in `PoC/` does it move into the main codebase, where the normal rules (tests, lint, conventions) apply again.

## PR & Issue Communication

Public comments and PR descriptions are for reviewers, not for narration.

### PR and issue comments
- Max ONE structured comment per task. Follow-up edits go into that same comment, or as a short new comment — never duplicate the full text again.
- Format: findings as a flat list — `file:line — issue — suggestion`. Max 30 lines.
- Forbidden in comments: plans, checklists, roadmaps, "next steps", TODOs, internal reasoning, task decomposition, copies of documentation, pasted build/test logs (link to the CI run instead).
- No comment-editing churn: do not rewrite or delete your comments repeatedly.

### PR description
- Sections exactly: `What` / `Why` / `Tests` / `Limitations`. Max 40 lines total. The diff speaks for itself.

Violation of the communication policy is a defect — a comment that needs cleanup is treated as a bug, same as a failing test.

## Project Commands

The repo is a Blood package (`package.blood` + `.blood` files under `src/`). The Blood toolchain is pinned in `flake.nix` to the official v0.0.23 linux-x86_64 release archive, verified by hash; `flake.lock` pins nixpkgs. Bump versions deliberately — Blood is pre-alpha and releases drop backward compatibility (each release ships an `api-diff.txt`).

```sh
nix develop              # dev shell: pinned blood + clang/lld/git
blood test               # inner loop after edits; rechecks only what changed
blood check              # typecheck & ownership (finish gate, with blood lint)
blood run                # build and run the entry (minecraft.main)
blood guide              # syntax and laws; `blood guide std` for stdlib signatures
```

The game itself is never committed (see Legal Boundaries below).

### Decompiling the Minecraft client

Run from the repository root. Requires `curl` and a JDK new enough for the target version's bytecode: 26.4 is Java 25 (class file major version 69), so use JDK 25+.

1. Resolve the version manifest and pick a version id (e.g. `26.4`, `26.4.1`; `-rc`/`-pre`/snapshot entries also exist):
   ```sh
   curl -sS -o /tmp/version_manifest_v2.json \
     https://launchermeta.mojang.com/mc/game/version_manifest_v2.json
   ```
2. Fetch that version's JSON (the manifest entry's `url` field, e.g. `https://piston-meta.mojang.com/v1/packages/<hash>/26.4.json`) and read `downloads.client.url` (client jar on `piston-data.mojang.com`). The same JSON also carries `downloads.server.url` and `assetIndex.url`.
3. Download the jar and the decompiler into `work/` (gitignored):
   ```sh
   mkdir -p work
   curl -sS -o work/client.jar '<downloads.client.url>'
   curl -sSL -o work/vineflower-1.12.0.jar \
     https://github.com/Vineflower/vineflower/releases/download/1.12.0/vineflower-1.12.0.jar
   ```
   Check https://github.com/Vineflower/vineflower/releases for a newer release; it must support the game's class file version.
4. Extract the jar, then decompile:
   ```sh
   python3 -c "import zipfile; zipfile.ZipFile('work/client.jar').extractall('work/classes')"
   java -Xmx16g -jar work/vineflower-1.12.0.jar --folder --skip-extra-files \
     work/classes/ decompiled/ > work/vf.log 2>&1
   ```
   Takes a few minutes on 20 cores; Vineflower defaults to one thread per core.
5. Verify:
   ```sh
   find decompiled -name '*.java' | wc -l   # must equal the count of top-level classes (names without '$') in the jar
   grep -c '^ERROR' work/vf.log             # expect 0
   ```

### Facts about 26.4 (verified 2026-12-25)

- The jar is **not obfuscated**: classes already carry official `net.minecraft.*` names, so no mapping/remapping step is needed and the output reads cleanly.
- Bytecode is Java 25 (class file major version 69).
- 11,760 class files → 7,536 top-level classes → 7,536 `.java` files (~57 MB, ~797k lines). Inner classes are folded into their outer class file.
- Zero decompilation errors with Vineflower 1.12.0 on OpenJDK 25.

## Project Overview

`minecraft-blood` is a port of Minecraft to the Blood programming language. The decompiled 26.4 client source under `decompiled/` is the local reference for how the game works; the port itself is the Blood package at the repo root (`package.blood` + `src/`), and the decompiled tree stays local as documentation only.

## Modular Design & Testing

The game is split into modules so it can be tested module by module. Each module has its own tests that cover it and its own `AGENTS.md` with instructions for working on that module. Module boundaries stay clean enough that a module's tests run on their own, without needing the rest of the game. Add a module's tests together with the module itself.

## Layout

- `AGENTS.md`, `.gitignore`, `.gitattributes`, `flake.nix` + `flake.lock` — repo standards and the pinned Blood toolchain.
- `package.blood`, `src/*.blood` — the Blood package (entry `minecraft.main`); build cache stays out of git (global `~/.cache/blood` since v0.0.23; `.blood/` ignored in case).
- `decompiled/` — Vineflower output. Gitignored. Never commit.
- `work/` — downloads and tooling: `client.jar`, extracted `classes/`, the Vineflower jar, `vf.log`. Gitignored; fully reproducible with the commands above.
- `PoC/` — field-test experiments, each its own Blood package; solutions are proven here before being injected into the main codebase.

## Legal Boundaries

- The decompiled source is a derivative of Mojang's copyrighted game code. It must never be committed, pushed, published, or redistributed, in whole or in part. `decompiled/` and `work/` are gitignored for exactly this reason — do not force-add them.
- Use the decompiled tree only as a local reference for understanding the game. Mod code you write is yours and may be committed normally.
- Do not republish Mojang jars, assets, or mappings either.

## Troubleshooting

- Vineflower's `--only=<pattern>` filter produced no output when the input was the jar directly; pass the extracted classes directory instead (as above).
- If a future Minecraft targets a newer Java than the installed JDK, upgrade the JDK first — Vineflower must support that class file version or it fails to load classes.
- Download URLs are per-version; never reuse piston-data object URLs across versions. The manifest and version JSON are the source of truth.
- Fewer `.java` files than `.class` files is expected (inner classes merge into the outer file); compare against top-level classes only.
