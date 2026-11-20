# Networking Labs - agent instructions

This is the shared instruction source for Codex, Claude, and other assistants. Keep shared conventions here; `CLAUDE.md` imports this file.

## Lab workflow

- Read `README.md` for setup and commands, `NEXT.md` for the current state; `learning-plan.md` for objectives; and `guide.md` for the concepts and topology behind a lab.
- Run Containerlab and Docker commands inside the documented Ubuntu lab environment. Use only one deployed lab at a time unless resources permit more.
- Use the README's deployment and cleanup commands. Simulate failures with interface changes or packet drops as documented; stopping containers can leave links broken.
- After changing a lab, run `tests/verify-labs.sh` with a regex selecting the affected labs in the Ubuntu environment. Report what was actually verified and any environment limits.
- Keep progress under "Current state and next action" in `NEXT.md`, with a `Next action:` line for the hub. Keep `README.md` to overview, setup and use, with no progress tracking.

## Learning Hub routine

- At session start, read `NEXT.md` for the current state and next action, and inspect the working tree. Preserve unfamiliar or uncommitted changes.
- When the sibling `../learning-hub` checkout is available, read its `README.md` and `FOCUS.md` before recommending priorities. Run `make -C ../learning-hub status` for an overview, and read relevant plans under `../learning-hub/roles/` for role-specific work. If the hub is unavailable, continue from this repo's recorded state.
- Keep cross-repo priorities, mode, and work on hold in the hub's `FOCUS.md`. Keep this repo's progress under "Current state and next action" in `NEXT.md`, with a `Next action:` line.
- Follow the hub routine: priorities rather than fixed schedules, short slots plus one deep project, and no catch-up after a pause. Switch to Interview mode only once a round is confirmed.
- At the end of a learning session, update that state with what actually happened, verification performed, unresolved questions, and the next concrete action so either assistant can continue. Record learner understanding only when reported or demonstrated.
- Keep durable context in tracked project files. `AGENTS.md` is the shared instruction source; `CLAUDE.md` imports it. If assistants work concurrently, use separate worktrees or agree on non-overlapping files, and give one assistant responsibility for consolidating progress updates.
