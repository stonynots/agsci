# agsci ⛵

Learning agricultural science (RNA-seq and spatial transcriptomics) by building small tools in Zig.

**Website:** https://stonynots.github.io/agsci/ · **Pipeline with results:** [docs/pipeline.md](docs/pipeline.md) · **Plan:** [docs/plan.md](docs/plan.md)

## Tools

| Command | What it does |
|---|---|
| `agsci fetch` | Downloads the first N read pairs of each run from ENA (subsampling while streaming) |
| `agsci qc` | Quality per position, GC and Q30, with an SVG chart |
| `agsci trim` | Trims poor-quality 3' ends of paired reads |
| `agsci norm` | Turns Salmon transcript estimates into gene counts, CPM and TPM |
| `agsci serve` | Previews the website on this computer |

## Quick start

```sh
zig build test            # Zig 0.17.1
zig build run -- help
sh scripts/pipeline.sh    # the whole pipeline; needs salmon, fastp, R + DESeq2
```

Data is never committed: `data/sources.zon` lists where to fetch it.

## The assignment (English translation)

### RNA-seq analysis

#### Preprocessing and quality control
- FastQC, fastp (removing low-quality sequences)
- and others

#### Mapping and quantification
- STAR + featureCounts
- Salmon (bulk)
- Cell Ranger (scRNA-seq)
- and others

#### Differential expression and functional analysis
- DESeq2
- edgeR (finding differentially expressed genes, DEGs)
- clusterProfiler (pathway analysis)
- and others

### Spatial transcriptome analysis (Visium, Xenium, and others)
In addition to the usual RNA-seq processing, the analysis combines tissue images with location information (coordinates).

#### Primary processing (alignment with the image, quantification)
- Space Ranger (Visium)
- Xenium Ranger (Xenium)
- and others

#### Integrated analysis frameworks
- Seurat (R)
- Scanpy + Squidpy (Python)

## The assignment (Japanese original)

### RNA-seq解析

#### 前処理・品質管理
- FastQC、fastp (低品質配列の除去)
- など

#### マッピング・定量
- STAR + featureCounts
- Salmon (Bulk)
- Cell Ranger (scRNA-seq)
- など

#### 発現変動・機能解析
- DESeq2
- edgeR (DEG 抽出)
- clusterProfiler (パスウェイ解析)
- など

### 空間的トランスクリプトーム解析 (Visium / Xenium など)
通常のRNA-seqの処理に加え、組織画像と位置情報（座標）を統合して解析します。

#### 一次処理 (画像との位置合わせ・定量)
- Space Ranger (Visium)
- Xenium Ranger (Xenium)
- など

#### 統合解析フレームワーク
- Seurat (R)
- Scanpy + Squidpy (Python)
