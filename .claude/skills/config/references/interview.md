# Config interview: four questions, two calls

Phrasing follows [`../../_shared/ask-style.md`](../../_shared/ask-style.md): every option says what changes in practice. Recommended option first. Questions are in the user's language; keys and values stay English.

## Call 1

**Q1. Models.** «Which models should the agents use?»

| Option | Writes |
|---|---|
| **Balanced (recommended):** Haiku scans, Sonnet writes code, Opus judges and reviews | `judgment_model: opus`, `model_reviewer: opus`, `model_implementer: sonnet` |
| **Cheaper:** Sonnet everywhere | all of the above `sonnet` |
| **Strongest judge:** Fable for judgment and review, Sonnet for code | `judgment_model: fable`, `model_reviewer: fable`, code roles `sonnet` |
| **Same as this session** | all `inherit` |

The session cannot list which models the account has, so this is asked, never probed.

**Q2. Interview depth.** «How much should the pipeline ask you versus decide itself?»

| Option | Writes |
|---|---|
| **Easy (recommended):** drafts almost everything, asks only blockers | `interview_depth: easy` |
| **Medium:** asks the decisions that matter, drafts the rest | `interview_depth: medium` |
| **Hard:** walks every branch with you | `interview_depth: hard` |

## Call 2

**Q3. Smoke check.** «What should run after each task?»

| Option | Writes |
|---|---|
| **Fast (recommended):** headless import only, no script errors | `gate_vet: true`, `gate_lint: false`, `gate_tests: false` |
| **Tidy:** also lint and format check | `gate_lint: true` |
| **With tests:** also run any GUT tests that exist | `gate_tests: true` |

**Q4. Commits.** «How should work be committed?»

<!-- CODEX PAUSED: Q4 also asked when Codex should review. Options were: with the recommended one, `codex_review: auto` (full route); «Codex every time», `codex_review: always`; «No Codex», `codex_review: never`; multiSelect with the commit choice. -->

| Option | Writes |
|---|---|
| **Recommended:** a feature branch, one commit per task and per document | `auto_commit: per_task`, `branch_strategy: feature` |
| **I commit myself** | `auto_commit: off` |

## Not asked

- `cmd_*`: empty = autodetect.
- `effort_*`: defaults are right.
- `godot_bin`: asked only when autodetect failed, as a free-text path.
