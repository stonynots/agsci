#!/bin/sh
# The bulk RNA-seq voyage, end to end: reads -> QC -> trim -> Salmon -> genes -> DESeq2.
# Run from the repo root: sh scripts/pipeline.sh
# Needs: zig 0.17.1, salmon, fastp, R with DESeq2 (see docs/pipeline.md).
set -eu

READS=${READS:-1000000}
SAMPLES="wagyu_1 wagyu_2 wagyu_3 steppe_1 steppe_2 steppe_3"
REF=data/ref/Bos_taurus.ARS-UCD2.0.cdna.all.fa.gz
REF_URL=https://ftp.ensembl.org/pub/release-116/fasta/bos_taurus/cdna/Bos_taurus.ARS-UCD2.0.cdna.all.fa.gz
FAT_GENES=SCD,FASN,ACACA,LPL,SREBF1,CEBPA,FABP4,ACTB,GAPDH  # PPARG and ADIPOQ lack symbols in Ensembl 116

zig build -Doptimize=ReleaseFast
A=./zig-out/bin/agsci
mkdir -p data/trimmed data/ref results/salmon results/fastp docs/figures

echo "== 1. Fetch the first $READS read pairs of each sample (finished files are skipped)"
$A fetch wagyu_muscle --reads "$READS"

echo "== 2. Quality check (one sample, both reads)"
$A qc data/wagyu_1_1.fastq.gz data/wagyu_1_2.fastq.gz \
  --svg docs/figures/qc_raw.svg --title "Raw reads: quality per position (wagyu_1)"

echo "== 3. Trim the poor-quality ends"
for s in $SAMPLES; do
  $A trim "data/${s}_1.fastq.gz" "data/${s}_2.fastq.gz" \
    "data/trimmed/${s}_1.fastq.gz" "data/trimmed/${s}_2.fastq.gz"
done
$A qc data/trimmed/wagyu_1_1.fastq.gz data/trimmed/wagyu_1_2.fastq.gz \
  --svg docs/figures/qc_trimmed.svg --title "Trimmed reads: quality per position (wagyu_1)"

echo "== 3b. Compare with fastp on one sample"
fastp --phred64 -w 4 -i data/wagyu_1_1.fastq.gz -I data/wagyu_1_2.fastq.gz \
  -j results/fastp/wagyu_1.json -h results/fastp/wagyu_1.html 2>&1 | grep -A3 "Filtering result" || true

echo "== 4. Salmon: count reads per transcript"
[ -f "$REF" ] || curl -L -o "$REF" "$REF_URL"
[ -d data/ref/salmon_idx ] || salmon index -t "$REF" -i data/ref/salmon_idx -k 31 -p 8
for s in $SAMPLES; do
  salmon quant -i data/ref/salmon_idx -l A -p 8 -q \
    -1 "data/trimmed/${s}_1.fastq.gz" -2 "data/trimmed/${s}_2.fastq.gz" -o "results/salmon/$s"
  echo "$s: $(grep percent_mapped "results/salmon/$s/aux_info/meta_info.json" | tr -dc "0-9." | cut -c1-4)% of pairs mapped"
done

echo "== 5. Genes: counts, CPM, TPM"
$A norm --ref "$REF" $(for s in $SAMPLES; do printf 'results/salmon/%s/quant.sf ' "$s"; done) \
  --genes "$FAT_GENES" --svg docs/figures/fat_genes.svg --title "Fat-making genes in muscle"

echo "== 6. DESeq2: Wagyu vs Chinese Red Steppes"
Rscript scripts/deseq2.R results/counts.tsv results docs/figures
