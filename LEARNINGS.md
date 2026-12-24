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
- ENA's file servers answer HTTPS with 403 but serve plain HTTP, and sometimes drop a connection → `agsci fetch` uses HTTP and tries 5 times; a broken file stays `.part`.
- Our Wagyu reads use the old Phred+64 quality code ("j" = Q42), binned to 8 values → tools must detect it; fastp needs `--phred64`.
- Ensembl 116 cattle (ARS-UCD2.0) has no PPARG gene symbol, and calls adiponectin "ADID", not ADIPOQ → check names before plotting.
- Zig: never return a slice of a local buffer; it points at memory that is gone (our first `serve` sent garbage MIME types).
- Zig: to clear the build cache, delete all of `.zig-cache`, not just `.zig-cache/o`.
- Deciding by file name is fragile: `x.fastq.gz.part` doesn't end in `.gz`, so it was written uncompressed → `createGzip` says it outright, and a test guards it.
- A shell pipe reports the exit code of its last command: `agsci fetch | grep` said "0" although fetch had failed.
- Zig 0.17.1: `File.Writer.init` on stdout writes at its own position from 0, so `agsci ... > log` overwrote earlier lines → use `initStreaming`.
- An older R gets older ready-made packages: on this Mac R 4.4 offers Seurat 5.4.0, R 4.6 offers 6.0.1 → update R before installing Seurat.
- Rebuilding a codespace keeps `/workspaces` but wipes the rest, Claude Code included → reinstall it after a rebuild.

## Impossible here (and what we do instead)
- STAR with the full cattle genome needs ~32 GB RAM; our Mac has 16 GB → Salmon, and STAR on one chromosome only (S9).
- Cell Ranger / Space Ranger run on Linux only and need ~64 GB RAM → use their published outputs.
- A GitHub Pages site is always public (private sites need Enterprise Cloud) → preview in the private repo's file view or with `agsci serve`.
- GitHub's file view shows `.html` as source code → preview interactive pages locally.
- Mermaid diagrams don't render on GitHub Pages → draw SVG.
- "Kobe Beef" is a protected brand → our 3D model is called "Wagyu".
- edgeR's helper package `statmod` needs a Fortran compiler, which this Mac lacks → DESeq2 only for now.
- R's `svg()` needs cairo + XQuartz, which this Mac lacks → R plots are PNG; Zig draws the SVG charts.
