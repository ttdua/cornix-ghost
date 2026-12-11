# Finalize Receipt

**Change**: `live-keys`
**Finalized at**: `2026-12-11 08:53`
**Outcome**: `pr-created`

---

## Branch state

- **Branch**: `feat/live-keys`
- **Base branch**: `main`
- **Final state**: `pr-open`
- **PR URL**: `https://github.com/ttdua/cornix-ghost/pull/11`

---

## Workspace

- **Worktree**: removed (`cornix-ghost.live-keys`, removed with `wt remove`; the branch `live-keys` was merged fast-forward into `feat/live-keys` and deleted). `feat/live-keys` stays checked out in `cornix-ghost.feat-live-keys`.
- **Cleanup**: `removed`

---

## PR comment

- **PR comment status**: `posted`

---

## Code review

- **Code review**: `approved`
- **Reviewer tier**: the user, on the plain chat channel (numbered options: Approve / Approve with notes / Request changes), after the agent reviews of each task, of the whole branch and of iteration 2
- **Commit range reviewed**: `38bc60c..c6da19e` (25 commits)

---

## Tests

- **Baseline status at finish**: `passing` (310 tests, run in the worktree and again on `feat/live-keys` after the fast-forward merge)

---

## Notes carried into the PR

- Verify outcome `PASS_WITH_WARNINGS`. Hand check done on USB and Bluetooth (device seen, quit locks the keyboard: observed; prompt, live keys, sleep/wake: reported by the user).
- Not verified: live idle CPU (main thread about 0 %, polling-thread cost) and a clean live-idle footprint (one 26 MB reading taken while keys may still have been moving).
- Residual risk W5: a hung `FE 05` from `resume()` after wake, or from the connect-time entry, is not cancelled on quit, so `FE 08` can miss the 300 ms bound.
- Quit with a poll in flight now blocks about 285 ms (fake device), inside the 300 ms bound with about 48 ms of headroom; not measured on a real Bluetooth keyboard.

---

## Next step

Wait for PR code review. After approval, run `/opsx-archive` on this feature branch (commits land here), push the archive commits to update the PR, then merge the PR (`gh pr merge --squash --delete-branch` or the GitHub UI); that single merge lands implementation and archive into main.
