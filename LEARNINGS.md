# Learnings

Lessons from the voyage, so we don't hit the same rock twice.
Add one line when something surprises us. Every "impossible" line says what we do instead.

## Learned
- Zig 0.17.1: `main` takes `std.process.Init`, and stdout is a buffered writer that needs `flush()`. Check the std source before using I/O APIs.
- `.gitignore`: a folder pattern like `data/` can't be un-ignored inside. Use `data/*` plus `!data/sources.zon` to keep one file.
- `/code-review` follows `REVIEW.md` only once it is on `main`.
- A pull request updates itself with every push to its branch, until it is merged.
- CI runs twice on a PR (once for the push, once for the PR). Harmless.
- `gh` needs the `codespace` scope to manage Codespaces: `gh auth refresh -h github.com -s codespace`.
- In the desktop app, the plan review shows only buttons, and approving means "start building". Discuss in plain chat instead.

## Impossible here (and what we do instead)
- STAR with the full cattle genome needs ~32 GB RAM; our Mac has 16 GB → Salmon, and STAR on one chromosome only (S9).
- Cell Ranger / Space Ranger run on Linux only and need ~64 GB RAM → use their published outputs.
- A GitHub Pages site is always public (private sites need Enterprise Cloud) → preview in the private repo's file view or with `python3 -m http.server`.
- GitHub's file view shows `.html` as source code → preview interactive pages locally.
- Mermaid diagrams don't render on GitHub Pages → draw SVG.
- "Kobe Beef" is a protected brand → our 3D model is called "Wagyu".
