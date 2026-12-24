# Plan: Agricultural Science and Zig Programming ⛵️

The one living plan for this repo: every change to the plan goes here, through the session's pull request. Finished sessions get a 🐳.

## Why
- A university assignment: learn an RNA-seq + spatial transcriptomics pipeline and build tools for it in Zig, shown here and on GitHub Pages.
- No deadline or grading: give it a try and stay positive.
- We start from zero in agricultural science, so the voyage teaches the basics first, one session at a time.

## Where we are
- S0 done 🐳 (2026-12-20).
- Demo built early (2026-12-20), so there is something to show: the Zig tools `fetch`, `qc`, `trim`, `norm`, `serve`, this website, and the bulk pipeline (Salmon + DESeq2) on 1M read pairs per sample. See [pipeline](pipeline.md). 🔧 marks a session whose tools exist but whose lesson is still to come.
- Discussed in detail: B1–B6, S1–S4. Still to discuss: S5 onward.
- Next: B1, then the lessons catch up with the tools.

## The assignment's main ideas
- QC: FastQC, fastp → S6, S7
- Mapping and counting: Salmon → S8; STAR + featureCounts → S9; Cell Ranger → S15
- Differential expression and pathways: DESeq2, edgeR → S11; clusterProfiler → S12
- Spatial (tissue image + coordinates): Space Ranger, Xenium Ranger → S16; [Seurat](seurat.md) → S15–S17; Scanpy + Squidpy optional

## Ground rules
- English for study and docs; Japanese on request. KISS = Keep It Simple and Stylish.
- Compact repo. Zig first, R next, Python only if needed.
- One session at a time: a lesson (pictures, glossary, 3 questions), then a demo, then a note in `docs/learn/`.
- Concise by default; go deeper on request or when a concept needs it.
- To reach `main`: one branch + one pull request per session; CI checks it; `/code-review` checks it; the owner merges.
- Project rules for Claude are in [`CLAUDE.md`](https://github.com/stonynots/agsci/blob/main/CLAUDE.md); review rules in [`REVIEW.md`](https://github.com/stonynots/agsci/blob/main/REVIEW.md).
- Lessons and dead ends go in [`LEARNINGS.md`](https://github.com/stonynots/agsci/blob/main/LEARNINGS.md), one line each.

## Decisions
- Data: public Wagyu muscle RNA-seq (GSE161967), subsampled; pig muscle Visium for spatial. Never committed.
- A 16 GB Mac: Salmon rather than full STAR; Cell Ranger / Space Ranger results used as published.
- Interface: a Zig CLI (`agsci qc reads.fastq`); Zig draws SVG charts, R draws the stats plots.
- Data catalogue: `data/sources.zon` lists each dataset by accession (e.g. a PRJNA number) or by direct URL.
  - `agsci fetch <name>` asks ENA for the file links, then streams the gzip and stops after N reads, so it subsamples while downloading.
  - Adding a dataset = adding a few lines. Optional: `agsci find wagyu` to search ENA for more.
- Pages from `docs/`: each step shows its command, its output and its chart.
  - Before S13, preview privately: the private repo's file view shows `docs/` Markdown and SVGs. A Pages site is always public.
  - Interactive `.html` (S14, S21): preview with `agsci serve` (localhost:8000), or a private Codespaces port.
- Design: traditional Japanese colours (和色) everywhere: pages, SVGs, Zig charts, the 3D steak.
  - 生成 kinari background, 墨 sumi text, 藍 ai links and headings, 朱 shu highlights; 臙脂 enji muscle, 象牙 zouge fat.
  - Contrast and colour-blind safety checked; exact hex values fixed when the pages are built.
- Fonts: Helvetica for text (then Hiragino Sans / Noto Sans JP); JetBrains Mono for code and numbers, from Google Fonts. One layout + one small CSS file.
- Visuals: SVG drawings in one shared style; PNG screenshots only when needed, under ~1 MB each, in `docs/figures/`.
- One Actions workflow: tests on every push; later, on `main`, build the `.wasm` and publish Pages.
- Zig skills grow along the way: files → loops and tests → hash maps → structs and maths → wasm → 2D arrays.

## Voyage map
We can stop at any session, adjust the rest of this map, then sail on.

### Leg 0 · Rigging: CI first
- S0 🐳 A tiny Zig scaffold + one test + the Actions workflow + `CLAUDE.md` + `REVIEW.md` + a formatting hook.
  - `build.zig`, `build.zig.zon`, `src/main.zig` (the CLI), `src/root.zig` (one test).
  - `.github/workflows/ci.yml`: on every push and pull request, `zig fmt --check`, `zig build test`, and no file over 1 MB.
  - `.gitignore` keeps data, results and sequencing files out of git (except `data/sources.zon`).
  - `.claude/settings.json`: after Claude edits a file, `zig fmt` tidies the Zig code.
  - Done: tests green on the Mac, in Codespaces and in Actions. Lesson note: [s0-rigging](learn/s0-rigging.md).

### Leg 1 · Harbour: background, no code
Each session: a lesson, a picture, 3 questions, and a note `docs/learn/<session>-*.md` ending with a short self-quiz. New terms go into the shared `docs/learn/glossary.md` (term, one-line meaning, example from our project).

**Basics: agricultural science from zero**
- B1 What agricultural science is: its fields, and where our project sits (animal → meat → genes).
  - Cover: the science of producing food from plants and animals, and doing it well (quality, efficiency, sustainability).
  - Cover: the main fields: crops, animals, soil and environment, food, engineering, economics; genetics and bioinformatics run across them all.
  - Cover: our route, animal science → meat science → genomics → bioinformatics, and the value chain from farm to table.
  - Cover: why Wagyu? A high-value food: its quality sets its price, its brand needs protecting, and it's exported worldwide.
  - Cover: a first look at bioinformatics, where biology meets computing and where our Zig tools live.
  - Cover: respect for life. Animals give their lives for our food; welfare rules on farms and in research; memorial services for animals (畜魂祭). Our project reuses public data, so no new animals are needed.
  - Picture: an SVG sea chart with the fields as islands and our route drawn through them.
  - Glossary seeds: agriculture, livestock, breed, trait, value chain, quality, animal welfare, genomics, bioinformatics.
  - Done when: we can say in 2–3 sentences where our project sits on the chart.
- B2 Life basics: cells, tissues, organs; DNA, genes, traits and inheritance.
  - Cover: cell → tissue → organ → animal; the nucleus is the captain's cabin keeping the logbook (DNA).
  - Cover: DNA (A, C, G, T); the genome (cattle: about 2.7 billion letters); chromosomes coiled like a yacht's rope, 30 pairs incl. X and Y; the pairs shuffle, so each calf is unique.
  - Cover: genes (about 20,000 in cattle); inheritance, alleles, SNPs; trait = genes + environment.
  - A peek at RNA: a copied page carried on deck. The full story is in S2.
  - Picture: an SVG telescope zoom: cow → muscle → cell → nucleus → DNA → gene.
  - Done when: we can explain how a gene passes from parents to a calf, and why two Wagyu can differ.
- B3 Cattle basics.
  - Cover: ruminants; the four Wagyu breeds; "Wagyu" abroad and the law.
  - Cover: breeding: pedigrees, the Tajima bloodline, genomic selection.
  - Cover: a Wagyu's life: calf about 9 months → market → fattening about 20 months → about 2.5 years; feeding.
  - Picture: an SVG timeline of that journey, plus the four breeds as icons.
  - Done when: we can name the four breeds and tell a Wagyu's journey from calf to market.
- B4 From animal to meat.
  - Cover: muscle becomes meat; aging.
  - Cover: grades (yield A–C × quality 1–5); BMS 1–12; what "good quality" means.
  - Cover: brands (rules, GI); economics (grade → price, exports) and the farmers' side (calf prices, imported feed, costly fattening, fewer but larger farms).
  - Picture: an SVG row of rib-eye slices from BMS 1 → 12, plus the A–C × 1–5 grid.
  - Done when: we can read "A5, BMS 10" and explain what it means.
- B5 How science works.
  - Cover: the method loop; experiment design (groups, controls, replicates); sampling and bias.
  - Cover: data shapes (genes × samples); mean, SD, the p-value idea, many tests (FDR preview); correlation is not causation.
  - Picture: the method loop as a compass, plus two dot groups with a small and a big difference.
  - Done when: we can explain why we need several animals per group, and what a p-value roughly means.
- B6 Public science data.
  - Cover: papers, peer review, open access, preprints; reading a paper and its "data availability" line.
  - Cover: NCBI, ENA, DDBJ; accessions (GSE, PRJNA, SAMN, SRR/ERR/DRR); reference genomes (Ensembl, ARS-UCD); citing and licences.
  - Picture: an SVG harbour map with three ports trading cargo, plus an accession tree: project → samples → runs.
  - Done when: we can follow GSE161967 down to its actual read files.

**Our project's background**
- S1 The big picture: our research question.
  - Cover: what makes Wagyu special: marbling (霜降り sashi), soft fat rich in oleic acid, and "Wagyu aroma" (和牛香), a sweet, coconut/peach-like smell from lactones when the meat is warmed.
  - Cover: our question: which genes are more or less active in Wagyu muscle than in a leaner breed? Our planned data compares Wagyu with Chinese Red Steppe cattle (GSE161967, checked in B6).
  - Cover: what we hope to see: fat-making genes (e.g. SCD, FASN, LPL, PPARG, FABP4) more active in Wagyu.
  - Cover: the pipeline as a route: reads → QC → counts → normalise → differential expression → pathways → spatial (where in the tissue).
  - Cover: how this links to real research: mass spectrometry measures the fats and aroma molecules; RNA-seq asks which genes make them.
  - Picture: an SVG voyage chart of the pipeline, from cow to chart, plus a marbled rib-eye cross-section.
  - Glossary seeds: marbling, intramuscular fat, oleic acid, aroma, lactone, gene expression, pipeline, research question, hypothesis.
  - Done when: we can say in 3 sentences what our pipeline asks and what result we hope to see.
- S2 Gene expression: the same logbook, different pages copied.
  - Cover: the central dogma: DNA → RNA → protein; transcription, splicing (exons, introns), translation (codons, ribosomes).
  - Cover: every cell has the same DNA, but each tissue switches on different genes; switch-proteins (transcription factors) such as PPARG for fat cells and MYOD1 for muscle.
  - Cover: expression level = how many mRNA copies a gene has; housekeeping genes (ACTB, GAPDH); expression changes with breed, age and diet, which is why we compare groups.
  - Cover: gene names and IDs: symbols (SCD) vs Ensembl IDs (ENSBTAG…); isoforms in one line.
  - Picture: an SVG of the captain's cabin (nucleus) copying pages (mRNA) to the deck, where ribosomes build proteins; a muscle cell and a fat cell with different genes lit up.
  - Glossary seeds: transcription, translation, mRNA, exon, intron, codon, transcription factor, housekeeping gene, isoform, Ensembl ID.
  - Done when: we can explain why a muscle cell and a fat cell from the same cow differ, and what "gene X is 4× higher" means.
- S3 Fat and flavour: the chemistry of a good steak.
  - Cover: fat depots (under the skin, between muscles, inside muscle, around organs); marbling = fat cells between muscle fibre bundles, built up during fattening.
  - Cover: fatty acids: saturated (palmitic C16:0, stearic C18:0) are straight and pack tightly; oleic (C18:1) has a kink, so the fat melts at a lower temperature and feels soft.
  - Cover: SCD turns stearic acid into oleic acid, a key gene for us; some brands set an oleic-acid minimum (e.g. Tottori's "Olein 55").
  - Cover: how it is measured: fat % and fatty acids by gas chromatography or near-infrared; aroma molecules by GC-MS.
  - Cover: aroma: lactones and other molecules form on warming; affected by genes, feed and fattening time.
  - Genes to watch in S11–S12: SCD, FASN, ACACA, LPL, PPARG, CEBPA, SREBF1, FABP4, ADIPOQ.
  - Picture: an SVG muscle cross-section with fat cells between fibres, plus a straight vs kinked fatty-acid chain.
  - Glossary seeds: fatty acid, saturated, unsaturated, oleic acid, melting point, adipocyte, lipogenesis, GC-MS.
  - Done when: we can explain why oleic acid makes fat softer and which gene helps make it.
- S4 How RNA-seq works: from muscle to FASTQ.
  - Cover: the lab steps: tissue → RNA extraction (quality score RIN) → keep mRNA (poly-A) → cut into pieces → copy to cDNA → add adapters (library) → sequencer.
  - Cover: Illumina sequencing by synthesis; short reads (100–150 letters), paired-end; about 20–30 million reads per sample.
  - Cover: reads are torn scraps of logbook pages: we match them back to the genome and count them; more reads ≈ more expression.
  - Cover: why normalise (S10): deeper samples and longer genes get more reads.
  - Cover: bulk vs single-cell vs spatial: a smoothie, a fruit salad, and a fruit salad that remembers where each fruit sat on the plate.
  - Hands-on (no code): read one FASTQ record (4 lines); decode a quality letter (Phred+33: "I" = Q40 = 1 error in 10,000).
  - Picture: an SVG assembly line from tissue to FASTQ, plus one FASTQ record with labels.
  - Glossary seeds: library, adapter, read, paired-end, depth, FASTQ, Phred quality, alignment, count.
  - Done when: we can read one FASTQ record and say what each line means.

### Leg 2 · Supplies
- S5 🔧 Install the tools; pin versions; build `agsci fetch` + the catalogue; fetch the Wagyu data. Zig: HTTP, gzip, streams.

### Leg 3 · Bulk RNA-seq
- S6 🔧 Reads and quality → fastp + a Zig QC report.
- S7 🔧 Trimming → a Zig trimmer.
- S8 k-mers → Salmon (🔧 running) + a Zig k-mer counter (later).
- S9 Optional: STAR + featureCounts on one chromosome.
- S10 🔧 Normalisation → Zig CPM / TPM.
- S11 🔧 Differential expression → DESeq2 (edgeR needs a Fortran compiler: later).
- S12 Pathways → clusterProfiler.
- S13 ⚓ First demo: repo public, Pages live, share the link; cite sources.
- S14 ✨ Live demo: Zig → WebAssembly, run in the browser.

### Leg 4 · Spatial
Seurat has its own page: [what it is, install, the route in code](seurat.md).

- S15 Single-cell basics → update R, install Seurat, run its PBMC 3k tutorial (2,700 blood cells).
- S16 Spatial basics: Visium vs Xenium → Seurat's Visium mouse brain tutorial.
- S17 Seurat on pig muscle Visium.
- S18 A Zig spatial binner + heatmap.
- S19 ⚓ Final demo; a Japanese summary if wanted.

### Beyond the horizon (extras)
- S20 A 2.5D gene map: each spot's gene activity shown as height over the tissue, in the browser.
- S21 A 3D Wagyu steak in Babylon.js (CDN, no build step, drawn by code; Zig wasm does the maths). Named "Wagyu", since "Kobe Beef" is a protected brand.
