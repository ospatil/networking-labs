# Networking Labs: Progress

Progress notes for the learning hub and for whichever assistant picks this repo up next. [README.md](README.md) covers setup and use.

## Current state and next action

- **Labs:** not started yet. The repo is on hold in the hub's `FOCUS.md`.
- **Diagrams:** every lab's topology diagram is a hand-drawn SVG in `diagrams/`, in the card style of the TIL repo's SA Pro study cards. When a lab changes, update its SVG by hand.
- **Guide explanations:** `guide.md` is gaining a concise explanation for each lab, in this order: the idea, concepts (each explained once, where it first appears), how it works, a bold lead stating what's counterintuitive, an AWS line, and optional detail in a collapsed section.
  - Done: Phase 1, the Phase 3 and Phase 4 intros (how routers forward packets and learn routes), Lab 3.4, Lab 5.8 and Phase 7.
  - The rest follows one phase per commit, written to the TIL repo's `AGENTS.md` writing rules, with AWS claims checked against AWS docs.
  - Writing review on 2026-11-20: added a phase contents list and completion status, clarified conditional claims, moved definitions earlier, replaced repeated definitions with links, marked links to unfinished explanations, and corrected punctuation and command formatting. Checked all 132 local links and heading anchors, code fences, details blocks and `git diff --check`. Lab configurations were unchanged; no lab tests were run. Remaining explanations are still pending in the order above.
- **Last test run:** on 2026-11-20, Lab 3.4, all of Phase 4 (including Lab 4.1's administrative distance exercise) and Phase 7 passed `tests/verify-labs.sh`, with Containerlab 0.82.0. Lab 7.2 passed three runs in a row.
- **Lab VM:** the `clab` VM was deleted on 2026-11-20. Recreate it with `./setup-multipass.sh` before the next lab or test run.
- Next action: continue the guide explanations with Phase 2, then start Lab 1.1 when the labs come off hold.
