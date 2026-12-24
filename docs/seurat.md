# Seurat

Seurat is a free R toolkit that turns thousands of single cells into a map: which kinds of cells are in a sample, and what each kind is doing. It handles spatial data too, which is why it is on our [assignment](index.md#the-assignment).

> **Where we are:** learning. We have not run Seurat on this project yet; the code below follows the official tutorials.

## The idea in five steps

Every dot is one cell. Press the steps in order, then pick a gene.

<div id="seurat-map"><noscript>This picture needs JavaScript.</noscript></div>
<script src="assets/seurat-map.js" defer></script>

*Simulated blood cells, not real measurements.*

Dots close together are similar cells. The gaps between islands, and their sizes, are not exact measurements. Seurat only numbers the groups: a person names them, using known marker genes.

## How it fits our project

| | Bulk RNA-seq | Single-cell | Spatial |
|---|---|---|---|
| Like | a smoothie | a fruit salad | a fruit salad that remembers where each fruit sat |
| One column of the table is | one animal's muscle sample | one cell | one spot on the tissue |
| Our tool | Salmon + DESeq2 ([done](pipeline.md)) | Seurat | Seurat |

So Seurat does not replace DESeq2. Our Wagyu data is bulk, six samples; Seurat needs single-cell or spatial data.

## Install

**1. Update R first.** Seurat asks for R 4.0 or later, but older versions of R get older ready-made packages. On an Apple silicon Mac, checked in December 2026:

| R | Ready-made Seurat |
|---|---|
| 4.4 | 5.4.0 |
| 4.6 | **6.0.1** (current) |

Get R from [CRAN](https://cran.r-project.org/bin/macosx/). RStudio is optional but handy for looking at plots. A new R (4.4 → 4.6) starts with an empty package library, so reinstall DESeq2 as well:

```r
install.packages("BiocManager")
BiocManager::install("DESeq2")
```

**2. Install and load Seurat.**

```r
install.packages("Seurat")
library(Seurat)            # small l: R cares about capitals
packageVersion("Seurat")
```

After replacing Seurat with another version, restart R. Otherwise the old one stays in memory.

**3. Add the helpers (optional).** Seurat works without them; they make it faster or lighter.

```r
setRepositories(ind = 1:3, addURLs = c("https://satijalab.r-universe.dev", "https://bnprks.r-universe.dev/"))
install.packages(c("BPCells", "presto", "glmGamPoi"))
```

`setRepositories` tells R where to look: 1 to 3 are CRAN and two Bioconductor shelves, and the two web addresses are extra shelves run by the package authors.

| Package | What it does | When we need it |
|---|---|---|
| **BPCells** | Keeps the big table on disk and reads only what it needs | Data too large for memory |
| **presto** | Finds marker genes much faster | Many cells: `FindMarkers()` |
| **glmGamPoi** | Fits the count model faster | `SCTransform()`, used for spatial data |

You don't call presto or glmGamPoi yourself: Seurat uses them when they are installed. BPCells you do call, to open a table from disk.

If the BPCells install fails, there is the GitHub version. It is built on your own machine and needs the HDF5 library first:

```r
remotes::install_github("bnprks/BPCells/r")
```

**About memory.** Visium HD measures tissue in tiny 2 µm squares, pooled into 8 µm ones for analysis: still hundreds of thousands of columns. On a 16 GB Mac we start with standard Visium, a few thousand spots. For bigger data there are BPCells and `SketchData()`, which works on a sample of the cells first.

## The standard route in code

You load one package, then pass one object from step to step. It carries everything: counts, clusters and maps. This is the official [PBMC 3k tutorial](https://satijalab.org/seurat/articles/pbmc3k_tutorial.html) in short: 2,700 human blood cells.

```r
counts <- Read10X(data.dir = "filtered_gene_bc_matrices/hg19/")
cells  <- CreateSeuratObject(counts, min.cells = 3, min.features = 200)

# 1. Quality: drop broken cells and doubles
cells[["percent.mt"]] <- PercentageFeatureSet(cells, pattern = "^MT-")
cells <- subset(cells, subset = nFeature_RNA > 200 & nFeature_RNA < 2500 & percent.mt < 5)

# 2. Prepare: make cells comparable, keep the informative genes
cells <- NormalizeData(cells)
cells <- FindVariableFeatures(cells)
cells <- ScaleData(cells)

# 3. Map and group
cells <- RunPCA(cells)
cells <- FindNeighbors(cells, dims = 1:10)
cells <- FindClusters(cells, resolution = 0.5)
cells <- RunUMAP(cells, dims = 1:10)
DimPlot(cells)

# 4. Name: which genes mark each group?
markers <- FindAllMarkers(cells, only.pos = TRUE)
FeaturePlot(cells, features = "MS4A1")   # lights up B cells
```

| Step | Compare with our bulk pipeline |
|---|---|
| Quality | `agsci qc`, but judging cells instead of reads |
| `NormalizeData` | CPM in `agsci norm`: the same idea, per cell, then a log |
| `RunPCA` | Our PCA plot, with thousands of dots instead of 6 |
| `FindAllMarkers` | DESeq2's question, asked between groups of cells |

The numbers (200, 2500, 5%, 10 dimensions) suit this blood dataset. They are choices, not rules. `^MT-` fits human gene names; other animals spell them differently.

**Spatial** adds the tissue picture. The [Visium tutorial](https://satijalab.org/seurat/articles/spatial_vignette.html) uses `SCTransform()` to normalise, then the same PCA, clusters and UMAP, then draws genes on the tissue with `SpatialFeaturePlot()`.

## Our lessons

These follow the [plan](plan.md), Leg 4. The install can happen any time.

| Lesson | What we do | Done when |
|---|---|---|
| S15 Single-cell basics | Install Seurat, run PBMC 3k | we can explain each step above and name three cell types |
| S16 Spatial basics | Run the Visium mouse brain tutorial | we can show one gene on the tissue and say what a spot is |
| S17 Our own question | Pig muscle Visium | we can say where in the muscle the fat genes are active |

Helpful first: B2 (cells and genes) and S2 (gene expression).

## Words

| Word | Meaning |
|---|---|
| Feature | A gene, in Seurat's language |
| Assay | One table of measurements inside the object |
| Cluster | A group of similar cells |
| Marker gene | A gene mostly active in one kind of cell |
| PCA | Squeezes thousands of genes into a few main directions |
| UMAP | Draws those directions as a flat map |
| Spot | One measuring point on a Visium slide, often covering several cells |

## Quick quiz

<details><summary>1. Why can't we put our six Wagyu and Steppe samples into Seurat and get cell types?</summary>
They are bulk: all the cells of a sample were mixed before measuring.
</details>
<details><summary>2. Seurat gives you "cluster 3". What is it?</summary>
A group of similar cells, no more. Marker genes and a person decide its name.
</details>
<details><summary>3. Your data is too big for memory. Which helper do you reach for?</summary>
BPCells: it keeps the table on disk.
</details>

## Sources

- [Seurat website](https://satijalab.org/seurat/) (Satija Lab): [install guide](https://satijalab.org/seurat/articles/install.html), tutorials, reference. [Source code](https://github.com/satijalab/seurat). [CRAN page](https://cran.r-project.org/package=Seurat).
- [BPCells](https://bnprks.github.io/BPCells/), [presto](https://github.com/immunogenomics/presto), [glmGamPoi](https://bioconductor.org/packages/glmGamPoi).
