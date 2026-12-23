# Codex cross-vendor review

> **PAUSED since 2026-12-23** (parent's decision: it kept blocking the pipeline). Do not run Codex or post `@codex review`, whatever `codex_review` says in `.claude/sdd.local.md`. The local [`qa`](./local-qa.md) agent takes its place.
> To bring it back, go through the diff of the commit that paused it (`git log --reverse -S"CODEX PAUSED" --oneline` lists it first): restore the lines marked `CODEX PAUSED`, set the `codex_review` default back to `auto`, and drop the "paused" wording in `CLAUDE.md`, `local-qa.md`, `settings-file.md`, `review`, `docs/workflow.md` and the `qa` agent. Local QA stays unless the parent says otherwise.

A second reviewer from a different vendor catches what a same-family model shares as a blind spot. `review` runs it in addition to the Claude `reviewer`, never instead of it.

## When

| `codex_review` setting | Runs on |
|---|---|
| `auto` (default) | `route: full` only |
| `always` | every review |
| `never` | never |

Skip silently (and say so in the review record) if `codex` is not on `PATH`.

## How

1. Write the prompt to `docs/features/<slug>/_review/codex-prompt.md`:
   - the base commit and `git diff --stat <base>..HEAD`
   - paths to `spec.md` §5, `sad.md`, the contract deltas, and `docs/architecture-map.md`
   - the review dimensions from `review/references/review-dimensions.md`, condensed
   - the output rule: every finding cites `file:line` and the AC or contract it touches; no finding without a citation; end with `REVIEW_CLEAN` if nothing is found
2. Run it read-only from the repo root:

   ```bash
   codex exec --sandbox read-only "$(cat docs/features/<slug>/_review/codex-prompt.md)" \
     > docs/features/<slug>/_review/codex-$(date +%F).md
   ```

3. Merge: keep only cited findings, tag each `source: codex`, and de-duplicate against the Claude reviewer's list (a finding both found is marked `source: both`, which raises its priority). Resolve them with the human like every other finding.

## On the PR

`ship` adds a line to the PR body suggesting `@codex review` on GitHub. Posting that comment is the human's call, never the agent's.

## Rules

- Codex never edits files in this flow (`--sandbox read-only`).
- Disagreement between the two reviewers is a signal to look closer, not a vote. The human decides.
- Never send secrets, keys or the child's personal data in the prompt. The prompt holds paths and the diff stat only; Codex reads the files itself.
