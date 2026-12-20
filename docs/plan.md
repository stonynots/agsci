# Plan: Agricultural Science and Zig Programming ⛵️

The living plan for this repo. Finished sessions get a 🐳.

## Why
- A university assignment: learn an RNA-seq + spatial transcriptomics pipeline and build tools for it in Zig, shown here and on GitHub Pages.
- No deadline or grading: give it a try and stay positive.
- We start from zero in agricultural science, so the voyage teaches the basics first, one session at a time.

## The assignment's main ideas
- QC: FastQC, fastp → S6, S7
- Mapping and counting: Salmon → S8; STAR + featureCounts → S9; Cell Ranger → S15
- Differential expression and pathways: DESeq2, edgeR → S11; clusterProfiler → S12
- Spatial (tissue image + coordinates): Space Ranger, Xenium Ranger → S16; Seurat → S17; Scanpy + Squidpy optional

## Ground rules
- English for study and docs. KISS = Keep It Simple and Stylish.
- Compact repo. Zig first, R next, Python only if needed.
- One session at a time: a lesson (pictures, glossary, 3 questions), then a demo, then a note in `docs/learn/`.
- To reach `main`: one branch + one pull request per session; CI checks it; `/code-review` checks it; the owner merges.
- Project rules for Claude are in [`CLAUDE.md`](../CLAUDE.md); review rules in [`REVIEW.md`](../REVIEW.md).

## Decisions
- Data: public Wagyu muscle RNA-seq (GSE161967), subsampled; pig muscle Visium for spatial. Never committed.
- A 16 GB Mac: Salmon rather than full STAR; Cell Ranger / Space Ranger results used as published.
- Interface: a Zig CLI (`agsci qc reads.fastq`); Zig draws SVG charts, R draws the stats plots.
- Data catalogue: `data/sources.zon` lists each dataset by accession (e.g. a PRJNA number) or by direct URL.
  - `agsci fetch <name>` asks ENA for the file links, then streams the gzip and stops after N reads, so it subsamples while downloading.
  - Adding a dataset = adding a few lines. Optional: `agsci find wagyu` to search ENA for more.
- Pages from `docs/`: each step shows its command, its output and its chart.
  - Interactive `.html` (S14, S21): preview with `python3 -m http.server` in `docs/` (localhost:8000).
- Design: traditional Japanese colours (和色): 生成 kinari background, 墨 sumi text, 藍 ai links and headings, 朱 shu highlights; 臙脂 enji muscle, 象牙 zouge fat. Contrast and colour-blind safety checked.
- Fonts: Helvetica for text (then Hiragino Sans / Noto Sans JP); JetBrains Mono for code and numbers. One layout + one small CSS file.
- Visuals: SVG drawings in one shared style; PNG screenshots only when needed, under ~200 KB each, in `docs/figures/`.
- One Actions workflow: tests on every push; later, on `main`, build the `.wasm` and publish Pages.
- Zig skills grow along the way: files → loops and tests → hash maps → structs and maths → wasm → 2D arrays.

## Voyage map

### Leg 0 · Rigging: CI first
- S0 🐳 A tiny Zig scaffold + one test + the Actions workflow + `CLAUDE.md` + `REVIEW.md` + a formatting hook.
  - `build.zig`, `build.zig.zon`, `src/main.zig` (the CLI), `src/root.zig` (one test).
  - `.github/workflows/ci.yml`: on every push and pull request, `zig fmt --check`, `zig build test`, and no file over 200 KB.
  - `.gitignore` keeps data, results and sequencing files out of git.
  - `.claude/settings.json`: after Claude edits a file, `zig fmt` tidies the Zig code.
  - Learn: what `build.zig` does, Zig `test` blocks, what CI is, how to read YAML, CLAUDE.md, REVIEW.md, hooks, `zig fmt`.
  - Done when: `zig build test` passes on the Mac, in Codespaces and in Actions, and the PR is merged. All done 2026-12-20; lesson note: [s0-rigging](learn/s0-rigging.md).

### Leg 1 · Harbour: background, no code
Basics: agricultural science from zero. Each B session ends with a note `docs/learn/bN-*.md`, a short self-quiz, and new terms in `docs/learn/glossary.md`.
- B1 What agricultural science is: its fields, and where our project sits (animal → meat → genes); why Wagyu; a first look at bioinformatics; respect for life (welfare rules, memorial services for animals; we reuse public data, so no new animals are needed).
- B2 Life basics: cell → tissue → organ; DNA, the genome, chromosomes, genes; inheritance, alleles, SNPs; trait = genes + environment.
- B3 Cattle basics: ruminants; the four Wagyu breeds; "Wagyu" abroad; breeding (pedigrees, the Tajima bloodline, genomic selection); a Wagyu's life from calf to market; feeding.
- B4 From animal to meat: muscle becomes meat; grades (yield A–C × quality 1–5); BMS 1–12; brands; economics and the farmers' side.
- B5 How science works: the method loop; groups, controls, replicates; sampling and bias; mean, SD, the p-value idea, many tests (FDR); correlation is not causation.
- B6 Public science data: papers and peer review; NCBI, ENA, DDBJ; accessions (GSE, PRJNA, SAMN, SRR/ERR/DRR); reference genomes (Ensembl, ARS-UCD); citing and licences.

Our project's background
- S1 The big picture: Wagyu, marbling, aroma, and what our pipeline will show.
- S2 Gene expression: DNA → RNA → protein, and why it differs between tissues.
- S3 Fat and flavour: marbling, oleic acid, aroma.
- S4 How RNA-seq works.

### Leg 2 · Supplies
- S5 Install the tools; pin versions; build `agsci fetch` + the catalogue; fetch the Wagyu data. Zig: HTTP, gzip, streams.

### Leg 3 · Bulk RNA-seq
- S6 Reads and quality → fastp + a Zig QC report.
- S7 Trimming → a Zig trimmer.
- S8 k-mers → Salmon + a Zig k-mer counter.
- S9 Optional: STAR + featureCounts on one chromosome.
- S10 Normalisation → Zig CPM / TPM.
- S11 Differential expression → DESeq2, edgeR.
- S12 Pathways → clusterProfiler.
- S13 ⚓ First demo: repo public, Pages live, share the link; cite sources.
- S14 ✨ Live demo: Zig → WebAssembly, run in the browser.

### Leg 4 · Spatial
- S15 Single-cell basics.
- S16 Spatial basics: Visium vs Xenium.
- S17 Seurat on pig muscle Visium.
- S18 A Zig spatial binner + heatmap.
- S19 ⚓ Final demo; a Japanese summary if wanted.

### Beyond the horizon (extras)
- S20 A 2.5D gene map: each spot's gene activity shown as height over the tissue, in the browser.
- S21 A 3D Wagyu steak in Babylon.js (drawn by code; Zig wasm does the maths). Named "Wagyu", since "Kobe Beef" is a protected brand.
