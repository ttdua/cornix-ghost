# Apply Receipt

**Change**: `ci-release`
**Iteration**: `1`
**Applied at**: `2026-12-11 15:44`
**Executor**: `subagent-driven-development` (agents: superspec.implementer, superspec.task-reviewer)

---

## Workspace

- **Worktree path**: `/Users/naicoi/Projects/oss/cornix-ghost.ci-release`
- **Worktree branch**: `ci-release`
- **Feature branch**: `feat/ci-release`
- **Base branch**: `main`

---

## Commits

- **Range**: `85835c0..f463c2d` (HEAD moves by this receipt commit)
- **Count**: `8`

---

## Tasks

- **Completed**: `12 of 14` checkboxes in tasks.md flipped to `- [x]`
- **Remaining**: 5.2 (open PR, confirm `ci-ok` green, mark required) and 5.3 (push `-rc` tag, confirm pre-release, re-run, launch on a clean Mac). Both need GitHub and a clean Mac; they are done at finalize/verify and recorded in `verify.md`.

---

## Contract deviations

- `release.yml` notarization hook condition: uses `if: github.ref_name == ''` (never true) instead of `if: false`, because actionlint rejects constant conditions. Internal; plan.md and design.md updated.
- `publish` checksum tool: `sha256sum -c` instead of `shasum -a 256 -c` (ubuntu runner). Same file format.
- `ci.yml` job `changes`: job-level `pull-requests: read` added (needed by dorny/paths-filter on pull_request); concurrency group is `ci-${{ github.event.pull_request.number || github.ref }}` so a fork PR from a branch named `main` cannot cancel a `main` run. plan.md and design.md updated.
- `gh release create` also passes `--title`.

---

## Lanes

| Task | Lane branch | Lane range | Review | Merge commit |
|---|---|---|---|---|
| Task 1 | sequential | 85835c0..0a3a316 | approve with notes (notes handled) | n/a |
| Task 2 | sequential | 0a3a316..3d59af0 | request changes, fixed in ba70410 | n/a |
| Task 3 | sequential | 3d59af0..7ac64e7 | approve with notes (handled in ba70410) | n/a |
| Task 4 | sequential | 7ac64e7..b066a6b | parent check of diff and greps | n/a |
| Task 5 | sequential | local checks only | whole-branch review: PASS | n/a |

---

## Next step

Run /opsx-verify. Manual items for verify.md: first `-rc` tag must confirm `--generate-notes` with `--notes-file`, that `gh release upload/edit <tag>` resolves a draft, and the draft re-run path; `ci-ok` must be set as the required check.
