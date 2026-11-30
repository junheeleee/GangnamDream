---
name: gangnamdream-dev
description: Develop, review, debug, test, localize, or produce visual/audio/UI assets for the Gangnam Dream Godot repository while preserving its story canon, queue protocol, player-owned work, bilingual surface, and targeted QA workflow. Use whenever Codex works inside the GangnamDream repo or the user refers to 강남드림 development.
---

# Gangnam Dream Development

Use the repository as the source. Do not copy project canon into this skill.

## Boot

1. Locate the repository root containing `CLAUDE.md`, `project.godot`, and `docs/context_manifest.json`.
2. Read `CLAUDE.md`.
3. Run `git status --short --branch`. Preserve unknown and user-owned changes.
4. Read `docs/CODEX_QUEUE.md`.
5. Read only the selected `docs/queue_active/<ID>.md`.
6. Open `docs/CONTEXT_INDEX.md` and load one matching task profile.

Do not load full logs, release notes, archives, or unrelated active orders by default.

## Work

- Work in batches (`DECISIONS` 2026-11-30): declare 5–10 small fixes in one commit, record them once at the end, and run the push checks once. Read big files (`MainGame.gd`, `StoryMode.gd`, event JSON) by `rg -n` and line range, not whole.
- For substantial work, mark the queue item `[~] 착수 — 만지는 파일: ...`, commit, and push before implementation.
- Search `docs/DECISIONS.md` by topic instead of reading it whole.
- Treat runtime as evidence. If it conflicts with a domain owner, determine whether the code or document is stale and align both deliberately.
- Keep edits scoped. Do not revert unrelated work and do not touch a dirty `project.godot` unless the user explicitly assigns it.
- For image work, read the target visual bible and continuity contract before generation. Recurring cast portraits, place backgrounds, and event CGs have different ownership.
- New active rasters also need declared `art_resolution_baseline.json` admission: add exact measured rows only, preserve existing dimensions/targets/bands, and retain enlargement debt.
- For audio work, use recorded or real-instrument sample sources only and preserve source manifests.
- Keep Korean source and English player surface aligned. Never move gameplay keys into translation overlays.

## Propose, and improve yourself

Read `docs/WORK_UNIT.md` for the current delegated decision authority before applying any user-approval wait below. Keep authority separate from actual human/native/physical observation; delegated in-scope decisions need evidence and scoped declarations, not repeated user signatures.

`docs/PROPOSALS.md` owns the rules. Before your first proposal read its rules and format (down to `## 열린 제안`), not this skill — a copy here would go stale. The closed history below that is not needed.

Three ways to handle what you find while working. **Most findings are the first kind.**

1. **Just do it** — typo, broken link, dead comment, a check that reports something false, a failure message that does not say how to fix it, an unregistered check, a stale generated document. Same commit, no proposal.
2. **Do it and record why** — inside scope but a reasonable person could disagree. Proceed, and put the reasoning in the commit message and `WORK_LOG.md` so the user can reverse it later.
3. **Stop and propose** — canon rules, story/cast/relationships, numbers outside the balance bands, a new system not in the queue, deleting anything, scope growth, finishing or removing a half-built feature, ratings/legal. File it and **do not start that one item.** Finish the rest of the work unit; a proposal must not halt the session.

**Eligibility is friction, not imagination.** If you did not hit it while working, it belongs in `docs/POST_LAUNCH_NOTES.md`. Five open proposals maximum, twenty-one days to a decision — `context_manifest_check.py` fails on both, and open ones surface in `docs/STATUS.md` where the user already looks.

Every proposal carries a recommendation. Listing options without choosing hands the work back. And if you cannot write **what the project keeps paying if nobody acts**, it is a preference, not a proposal — do not file it.

**The cheapest self-improvement is one line.** When this session cost you time — a tool you could not find, an assumption that was wrong, an order whose boundary was unclear — add one line to the skill or the owning document in the same commit. That is category 1 and needs no permission. **Add a line only where it would have saved you; a skill that grows every session stops being read.**

## Verify

**Let the repository choose the checks. Do not run the full audit while iterating** — it takes 1–1.7 hours in CI, and `audit_select` resolves a docs-only change in under a second.

```bash
python3 tools/audit_select.py --base main   # 변경이 요구하는 검사만 고른다
```

An unmatched path deliberately demands the full audit; that is the safe default, not a bug. Register a new check in `tools/audit_scope.json` — `--verify` fails on an unregistered one.

Use `audit_select.py --list -- <paths...>` to inspect the selection only; omitting `--list` executes it, including engine checks, and is not a safe substitute for isolated targeted runs.

When approved prose replaces a fact-guard phrase, check the affected required/forbidden literals and real-object negative tests together; preserve the fact boundary without requiring the deleted wording.

Before each push (once per batch, `DECISIONS` 2026-11-29·11-30):

```bash
python3 tools/chapter5_human_reject_audit.py
python3 tools/narrative_continuity_audit.py
python3 tools/context_manifest_check.py
python3 tools/audit_select.py --base main
python3 tools/en_coverage_check.py   # Korean/English surface changed
git diff --check
```

Run the full `tools/audit.sh` only where `CLAUDE.md` 검증 says so (active order names a shared schema/scheduler/ending change, chapter approval, demo/full RC). CI runs it on every push anyway.

`docs/STATUS.md` is generated, never hand-edited. CI reports staleness as an advisory warning; generator errors still block. Regenerate when an updated view is needed, optionally alongside substantive work, never as a required STATUS-only follow-up commit. Strict `--check` remains available for an explicit freshness check:

```bash
python3 tools/project_dashboard.py --md docs/STATUS.md
```

Several checks are ratchets with a recorded baseline: `surface_coherence_audit`, `identity_signature_audit`, `feature_liveness_audit`, `peak_scene_chain_audit`. **A known defect passes and a new one fails.** When one improves, update its baseline in the same commit so the debt cannot creep back. Never widen a baseline to make a failure go away — fix the change or say why the ratchet is wrong.

Use only relevant ScreenshotQA scopes while iterating. Treat automated visual/audio checks as contract evidence, not human taste approval.

After quitting an isolated native app, do not reselect/reactivate its UI binding: that can relaunch it without the isolated environment. Confirm exit with read-only process/log checks instead.

Pass the current app binding explicitly to persistent UI capture helpers; a closure may retain the pre-bind undefined value across calls.

If a release executable refuses path overrides or fails pre-autoload isolation admission, do not retry its normal boot: startup alone can write player settings; use an already namespaced build or a clearly labelled official-engine/PCK diagnostic.

For headless Godot checks, require the exact success marker **and** scan both stdout and the Godot log for parse/script/engine errors. Godot may exit `0` or print a late marker after a script error, so exit status or marker alone is not evidence.

Even `--check-only` can touch the real recovery lock and cannot validate autoload-dependent fixtures alone; use the proven pre-autoload isolated bootstrap for project checks, never a late Node `_ready()` override or an unisolated parse shortcut.

**A green audit means the contracts held, not that the work is good.** Keep `docs/human_gates.json` as actual human-evidence history and use the separate delegated review procedure in `docs/WORK_UNIT.md` for current agent decisions. Report completed scope and unobserved limitations separately. Move a human gate to `done` only when a human judged it, with actual evidence; agent authority does not supply that observation.

## Close

1. Update the live state in `CLAUDE.md`.
2. Add the newest entry to `docs/WORK_LOG.md`.
3. Update only the owner ledger required by the change.
4. Mark the queue item complete or state its real remaining gate.
5. Stage only intended files, commit, and push the current branch.
6. Write the next starting point in the queue/active order. The next batch of the same order may continue in this session; end it and start fresh from `CLAUDE.md` when the order or kind of work changes, the session passes a day, or the conversation starts being auto-summarized.
