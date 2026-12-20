# agsci
Learning agricultural science (RNA-seq and spatial transcriptomics) by building small tools in Zig.

## Rules
- KISS: Keep It Simple and Stylish. Small files, small functions, clear names.
- Zig 0.17.1 first; R for statistics (DESeq2, edgeR, clusterProfiler); Python only if needed.
- Zig's standard library changes between versions: check the 0.17.1 std source before using I/O APIs.
- Every Zig tool has tests; `zig build test` must pass.
- Docs in English. Lesson notes go in `docs/learn/`, the plan in `docs/plan.md`.
- Keep the repo compact: never commit data or build output; figures go in `docs/figures/`, under ~1 MB each.
- No names of the professor or lab in public files; cite only published papers and data.
- One branch and one pull request per session; the owner merges.
- Read `LEARNINGS.md` first; add one line when something surprises us or turns out impossible.

## Commands
- `zig build test`: run the tests
- `zig build run -- <command>`: run the CLI
- `zig build run -- serve`: preview `docs/` at http://localhost:8000 (Zig, no Python)
- `sh scripts/pipeline.sh`: run the whole bulk RNA-seq pipeline (needs salmon, fastp, R + DESeq2)
