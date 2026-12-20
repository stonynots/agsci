# The bulk RNA-seq pipeline

From raw reads to "which genes differ between Wagyu and a leaner breed", one step at a time.
Every command below is real, and `sh scripts/pipeline.sh` runs them all on a 16 GB Mac: the download takes 15–30 minutes (ENA decides), building the Salmon index about 3 minutes the first time, and everything else about 1 minute.

![The route: fetch, QC, trim, count, genes, compare](figures/route.svg)

> **Demo scale.** We use the first 1 million read pairs of each sample (about 4.5% of the ~22 million).
> That is plenty to test the route, but the first reads of a file are not a random sample, and fewer reads means less power.
> The full data would take about 20× longer.

## The data

| Sample | Breed | Run |
|---|---|---|
| wagyu_1, wagyu_2, wagyu_3 | Japanese Black (Wagyu) | SRR13107018–20 |
| steppe_1, steppe_2, steppe_3 | Chinese Red Steppes | SRR13107021–23 |

*Longissimus dorsi* (rib-eye) muscle, paired-end 100-base reads, from GEO [GSE161967](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE161967) (Li et al. 2023).
The list lives in [`data/sources.zon`](https://github.com/stonynots/agsci/blob/main/data/sources.zon); the reads themselves are never committed.

## 1. Fetch: stream and subsample

```sh
agsci fetch wagyu_muscle --reads 1000000
```

`agsci fetch` asks ENA's API for each run's file links, streams the gzip file over HTTP, and stops after N reads, so a 1.4 GB file costs only ~70 MB of download.

```
wagyu_muscle (PRJNA680176): 6 runs, first 1000000 reads each
  wagyu_1 SRR13107018 -> data/wagyu_1_1.fastq.gz: 1000000 reads
  wagyu_1 SRR13107018 -> data/wagyu_1_2.fastq.gz: 1000000 reads
  ...
  steppe_3 SRR13107023 -> data/steppe_3_2.fastq.gz: 1000000 reads
```

ENA's servers sometimes drop a connection, so `fetch` tries each file up to 5 times, writes to a `.part` file, and skips files it already has: running it again resumes.

## 2. Quality check

```sh
agsci qc data/wagyu_1_1.fastq.gz data/wagyu_1_2.fastq.gz --svg docs/figures/qc_raw.svg
```

```
file       reads    length  gc_%  q30_%  phred
wagyu_1_1  1000000  100     56.4  94.6   +64
wagyu_1_2  1000000  100     56.4  89.2   +64
```

![Quality per position in the raw reads of wagyu_1](figures/qc_raw.svg)

How to read it: each line is the mean quality at each position in the read; the shaded band holds the middle 80% of bases (10th–90th percentile).
Quality 30 means 1 wrong base in 1,000. Read 2 is a little worse than read 1, which is normal.

A surprise: these files use the old **Phred+64** code (the letter `j` means Q42), and the qualities are binned to 8 values (Q2 to Q42). `agsci qc` detects the code from the lowest letter it sees.

## 3. Trim

```sh
agsci trim data/wagyu_1_1.fastq.gz data/wagyu_1_2.fastq.gz data/trimmed/wagyu_1_1.fastq.gz data/trimmed/wagyu_1_2.fastq.gz
```

`agsci trim` cuts the poor-quality 3' end of each read with the same rule as BWA and cutadapt (`-q 20`), drops a pair if either read ends up shorter than 36 bases, and writes the modern Phred+33 code.

```
wagyu_1_1:  998804 of 1000000 pairs kept (99.9%), 99.7% of bases kept, Phred+64 -> Phred+33
wagyu_2_1:  998722 of 1000000 pairs kept (99.9%), 99.7% of bases kept, Phred+64 -> Phred+33
wagyu_3_1:  998896 of 1000000 pairs kept (99.9%), 99.7% of bases kept, Phred+64 -> Phred+33
steppe_1_1: 998788 of 1000000 pairs kept (99.9%), 99.7% of bases kept, Phred+64 -> Phred+33
steppe_2_1: 998845 of 1000000 pairs kept (99.9%), 99.7% of bases kept, Phred+64 -> Phred+33
steppe_3_1: 998444 of 1000000 pairs kept (99.8%), 99.6% of bases kept, Phred+64 -> Phred+33
```

These reads were already clean, so trimming changes little. As a cross-check, fastp (`--phred64`, default settings) on wagyu_1 lets 1,999,322 of 2,000,000 reads pass (99.97%); we keep 99.88% of pairs. Close, with ours a little stricter.

![Quality per position after trimming](figures/qc_trimmed.svg)

## 4. Count reads per transcript: Salmon

```sh
salmon index -t Bos_taurus.ARS-UCD2.0.cdna.all.fa.gz -i salmon_idx -k 31
salmon quant -i salmon_idx -l A -1 trimmed_1.fastq.gz -2 trimmed_2.fastq.gz -o results/salmon/wagyu_1
```

Salmon matches each read pair to the transcripts it could come from (using k-mers of 31 letters) and estimates how many reads each transcript got.
The reference is the cattle transcriptome from Ensembl release 116 (about 51,000 transcripts).

| Sample | wagyu_1 | wagyu_2 | wagyu_3 | steppe_1 | steppe_2 | steppe_3 |
|---|---|---|---|---|---|---|
| Pairs mapped | 89.5% | 88.9% | 89.5% | 89.5% | 89.2% | 89.0% |

Nearly 90% of read pairs find a transcript, evenly across samples: a good sign. Salmon also detected the library type: unstranded, pairs facing inward (`IU`).

## 5. From transcripts to genes: counts, CPM, TPM

```sh
agsci norm --ref Bos_taurus.ARS-UCD2.0.cdna.all.fa.gz results/salmon/*/quant.sf --genes SCD,FASN,... --svg docs/figures/fat_genes.svg
```

A gene can have several transcripts, so `agsci norm` adds them up per gene, reading the gene of each transcript from the reference's headers.

- **Counts**: estimated reads per gene. DESeq2 needs these.
- **CPM** (counts per million): counts scaled so each sample sums to 1,000,000, to compare samples sequenced to different depths.
- **TPM** (transcripts per million): also corrects for gene length, to compare genes within a sample.

```
results/counts.tsv: 21269 genes x 6 samples
results/cpm.tsv: 21269 genes x 6 samples
results/tpm.tsv: 21269 genes x 6 samples
```

![Fat-making genes in muscle, Wagyu vs Steppe](figures/fat_genes.svg)

The genes behind marbling and soft fat (SCD, FASN, ACACA, LPL, SREBF1, CEBPA, FABP4), next to two "housekeeping" genes that every cell uses (ACTB, GAPDH).
At this depth the two breeds overlap: no clear difference yet. Fat-making genes are mostly active in the fat cells between muscle fibres, a small part of each sample, so they need more reads (or spatial data) to show up.
PPARG and adiponectin are missing: Ensembl 116 gives PPARG no gene name, and calls adiponectin "ADID".

## 6. Differential expression: DESeq2

```sh
Rscript scripts/deseq2.R results/counts.tsv results docs/figures
```

DESeq2 models the counts of each gene, compares the two breeds, and corrects the p-values for testing thousands of genes at once (adjusted p-value, FDR).

```
6099 genes tested; 27 with padj < 0.05: 18 higher in Wagyu, 9 higher in Steppe
 symbol log2FoldChange         padj
 ANKRD2       2.012457 1.213988e-06
   CISH      -2.797535 1.213988e-06
  CRYAB       1.292157 1.106948e-05
   SYNC       1.779496 1.072668e-03
  IRAG1       2.286434 1.145251e-03
  PITX3       2.499441 1.209387e-03
  MYOM3       1.266494 2.242039e-03
S100A14       1.863651 3.821867e-03
  GSTM3       2.328608 6.607236e-03
  ANXA2       1.469202 6.607236e-03
```

A log2 fold change of 2 means 4 times as active in Wagyu; −2 means 4 times as active in Steppe. Only genes with at least 10 reads in at least 3 samples are tested (6,099 of 21,269).

![Samples on the first two principal components](figures/pca.png)

The PCA squeezes each sample's thousands of gene levels into two numbers. The breeds separate along PC2 (22% of the variation), and steppe_3 sits apart from the rest along PC1 (33%): with 3 animals per group, one unusual animal matters.

![Volcano plot: Wagyu vs Chinese Red Steppes](figures/volcano.png)

Each dot is a gene: left–right is how much it changes, up is how sure we are. Above the dashed line the adjusted p-value is below 0.05.

**A first reading, not yet a conclusion.**
Several genes higher in Wagyu build or protect muscle fibres: ANKRD2, CRYAB, MYOM3, SYNC, and the muscle regulator MEF2C. That hints at a difference in muscle fibre make-up between the breeds.
Higher in Steppe is CISH, a brake on growth-hormone signalling, together with IGFBP5 and VEGFA.
With 1M reads and 3 animals per group, these are leads to check against the full data and the published study.

## What's next

- Compare our gene list with the published one (Li et al. 2023) and run the full data.
- Pathways: which biological processes do the changed genes share? (clusterProfiler, S12)
- Then single-cell and spatial transcriptomics: *where* in the muscle are these genes active?

## Tools and references

- Zig 0.17.1: `agsci` ([source](https://github.com/stonynots/agsci/tree/main/src)).
- Salmon: Patro R. et al. (2017) *Nature Methods* 14:417–419. fastp: Chen S. et al. (2018) *Bioinformatics* 34:i884–i890. DESeq2: Love M.I., Huber W., Anders S. (2014) *Genome Biology* 15:550.
- Data: Li G. et al. (2023) *Int J Mol Sci* 24:387; Fang X. et al. (2021) *Front Vet Sci* 8:634577. Reference: Ensembl release 116.
