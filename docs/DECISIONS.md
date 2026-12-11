# Decisions

One entry per decision: date, what, why. Open questions are in
[PLAN.md](PLAN.md), section 9; they move here when decided.

## 2026-12-11

**D1. Repository on peel, tracked on GitHub.** `~/Software/FPGA/Atari7800_C5G`
on peel, branch `main`. peel has no GitHub credentials yet, so pushes go
through the Mac.

**D2. Board documents are not committed.** The C5G manual and schematic are
Terasic's copyright (the schematic forbids reproduction), and the datasheets
belong to their makers. They live in `docs/vendor/` (git-ignored) on peel.
`docs/C5G_BOARD.md` records where each came from, with SHA-256 hashes, and
holds the pin facts with page citations.

**D3. Pin facts come from Terasic's project file, checked against the
manual.** Every pin in `C5G_BOARD.md` is taken from
`C5G_Default.qsf` (System CD v1.3.0) with its bank from the matching `.pin`
report; the manual's tables agree on all 310 pins compared. Header pin
numbers, the HEX2/HEX3 sharing, bank voltages and the HDMI audio test points
come from schematic Rev B (sheets 9, 14, 17, 19).

**D4. The user's CSVs are kept as given.** `docs/pins.csv` and
`docs/boards.csv` are the working signal list and comparison as received;
where they disagree with the board, PLAN.md section 2 says so rather than
editing them.

**D5. No HDL before the plan is approved.**
