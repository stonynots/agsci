# agsci ⛵

Learning agricultural science (RNA-seq and spatial transcriptomics) by building small tools in [Zig](https://ziglang.org).

A university assignment, sailed one session at a time. We started from zero in agricultural science.

## Our question

Wagyu beef is famous for its marbling: fine streaks of soft fat inside the muscle.
**Which genes are more or less active in Wagyu muscle than in a leaner breed?**

We use public RNA-seq data: *longissimus dorsi* muscle from 3 Japanese Black (Wagyu) and 3 Chinese Red Steppes cattle ([GEO GSE161967](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE161967)).

## What works today

![The route: fetch, QC, trim, count, genes, compare](figures/route.svg)

| Step | Tool | Made with |
|---|---|---|
| Fetch reads from ENA, subsampling while downloading | `agsci fetch` | Zig |
| Quality check, with an SVG chart | `agsci qc` | Zig |
| Trim poor-quality read ends | `agsci trim` (and fastp, to compare) | Zig |
| Count reads per transcript | Salmon | C++ tool |
| Genes: counts, CPM, TPM, and a gene chart | `agsci norm` | Zig |
| Differential expression | DESeq2 | R |
| Preview this site locally | `agsci serve` | Zig |

**→ See the [pipeline](pipeline.md): every command, its output and its chart.**

## Next on the chart

- Lessons from the basics: agricultural science, genes, cattle, meat quality, the scientific method, public data.
- Pathways (clusterProfiler), then single-cell and spatial transcriptomics with [Seurat](seurat.md).
- The full route is in the [plan](plan.md); lesson notes are in [lessons](learn/).

## Try it

```sh
git clone https://github.com/stonynots/agsci && cd agsci
zig build test                 # Zig 0.17.1
zig build run -- help
sh scripts/pipeline.sh         # needs salmon, fastp, R + DESeq2
```

## Data and credits

- Reads: GEO [GSE161967](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE161967), BioProject PRJNA680176, from ENA.
  Published in Li et al. 2023, *Int J Mol Sci* 24:387 ([doi:10.3390/ijms24010387](https://doi.org/10.3390/ijms24010387)) and Fang et al. 2021, *Front Vet Sci* 8:634577 ([doi:10.3389/fvets.2021.634577](https://doi.org/10.3389/fvets.2021.634577)).
- Reference: Ensembl release 116, cattle genome ARS-UCD2.0 (cDNA).
- Tools: Salmon (Patro et al. 2017, *Nat Methods*), fastp (Chen et al. 2018, *Bioinformatics*), DESeq2 (Love et al. 2014, *Genome Biol*).

## The assignment

The tools and steps to learn, as given to us: English translation first, then the Japanese original.

> **RNA-seq analysis**
>
> *Preprocessing and quality control*
>
> - FastQC, fastp (removing low-quality sequences)
> - and others
>
> *Mapping and quantification*
>
> - STAR + featureCounts
> - Salmon (bulk)
> - Cell Ranger (scRNA-seq)
> - and others
>
> *Differential expression and functional analysis*
>
> - DESeq2
> - edgeR (finding differentially expressed genes, DEGs)
> - clusterProfiler (pathway analysis)
> - and others
>
> **Spatial transcriptome analysis (Visium, Xenium, and others)**
>
> In addition to the usual RNA-seq processing, the analysis combines tissue images with location information (coordinates).
>
> *Primary processing (alignment with the image, quantification)*
>
> - Space Ranger (Visium)
> - Xenium Ranger (Xenium)
> - and others
>
> *Integrated analysis frameworks*
>
> - Seurat (R)
> - Scanpy + Squidpy (Python)

原文 (Japanese original):

> **RNA-seq解析**
>
> *前処理・品質管理*
>
> - FastQC、fastp (低品質配列の除去)
> - など
>
> *マッピング・定量*
>
> - STAR + featureCounts
> - Salmon (Bulk)
> - Cell Ranger (scRNA-seq)
> - など
>
> *発現変動・機能解析*
>
> - DESeq2
> - edgeR (DEG 抽出)
> - clusterProfiler (パスウェイ解析)
> - など
>
> **空間的トランスクリプトーム解析 (Visium / Xenium など)**
>
> 通常のRNA-seqの処理に加え、組織画像と位置情報（座標）を統合して解析します。
>
> *一次処理 (画像との位置合わせ・定量)*
>
> - Space Ranger (Visium)
> - Xenium Ranger (Xenium)
> - など
>
> *統合解析フレームワーク*
>
> - Seurat (R)
> - Scanpy + Squidpy (Python)
