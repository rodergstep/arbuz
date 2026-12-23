# Local QA before every pull request

The [`qa`](../../agents/qa.md) agent checks the branch **on this machine, before the push**. It replaces the Codex review while that is paused ([`codex-review.md`](./codex-review.md)). It applies to every pull request, on every route, also when no skill is running.

1. Commit the work, so the agent sees exactly what will be pushed.
2. Dispatch `subagent_type: "qa"` with the branch name and one or two sentences on what the change is for. Don't describe how it was built or what you already checked: fresh eyes are the point. If the type isn't available, use `general-purpose` and tell it to read and follow `.claude/agents/qa.md`.
3. Act on the verdict:
   - `QA_PASS` → push and open the pull request. Fix a minor finding only when it is quick and safe.
   - `QA_FAIL` → fix the blockers, commit, and run `qa` again on the changes since the last checked commit. After two failed rounds, stop and show the parent what is left.
   - `QA_INCOMPLETE` → run the missing check where Godot 4.7 is available (normally the Mac). If that isn't possible, ask the parent; never call it passed.
4. Put the verdict, the checks that ran and any open minor findings in the pull request's Review section.
5. New commits after a pass need a re-check of those commits before they are pushed.

Don't post `@codex review`, and don't wait for Codex before merging. The rules on who may push and merge don't change.
