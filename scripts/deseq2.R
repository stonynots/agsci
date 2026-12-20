# Differential expression: Wagyu vs Chinese Red Steppes, with DESeq2.
# Usage: Rscript scripts/deseq2.R results/counts.tsv results docs/figures
suppressMessages(library(DESeq2))

args <- commandArgs(trailingOnly = TRUE)
counts_path <- if (length(args) >= 1) args[1] else "results/counts.tsv"
out_dir <- if (length(args) >= 2) args[2] else "results"
fig_dir <- if (length(args) >= 3) args[3] else "docs/figures"

# Traditional Japanese colours, as in the Zig charts.
kinari <- "#FBFAF5"; sumi <- "#595857"; ai <- "#165E83"; shu <- "#EB6101"

# Salmon gives estimated counts with decimals; DESeq2 wants whole numbers.
tab <- read.delim(counts_path, check.names = FALSE)
counts <- round(as.matrix(tab[, -(1:2)]))
rownames(counts) <- tab$gene_id
group <- factor(sub("_.*", "", colnames(counts)), levels = c("steppe", "wagyu"))
samples <- data.frame(group, row.names = colnames(counts))

# Keep genes with at least 10 reads in at least 3 samples.
dds <- DESeqDataSetFromMatrix(counts, samples, ~ group)
dds <- dds[rowSums(counts(dds) >= 10) >= 3, ]
dds <- DESeq(dds, quiet = TRUE)
res <- results(dds, contrast = c("group", "wagyu", "steppe"), alpha = 0.05)

out <- data.frame(gene_id = rownames(res),
                  symbol = tab$symbol[match(rownames(res), tab$gene_id)],
                  as.data.frame(res))
out <- out[order(out$padj), ]
write.table(out, file.path(out_dir, "deseq2.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)

sig <- !is.na(out$padj) & out$padj < 0.05
cat(nrow(out), "genes tested;", sum(sig), "with padj < 0.05:",
    sum(sig & out$log2FoldChange > 0), "higher in Wagyu,",
    sum(sig & out$log2FoldChange < 0), "higher in Steppe\n")
cat("Top 10 genes:\n")
print(head(out[, c("symbol", "log2FoldChange", "padj")], 10), row.names = FALSE)

# PCA: do the samples group by breed?
vsd <- vst(dds, blind = TRUE, nsub = min(1000, nrow(dds)))
pca <- prcomp(t(assay(vsd)))
share <- round(100 * pca$sdev^2 / sum(pca$sdev^2))
# PNG, not SVG: R's svg() needs cairo + XQuartz, which this Mac lacks.
png(file.path(fig_dir, "pca.png"), width = 1200, height = 900, res = 200, bg = kinari)
par(fg = sumi, col.axis = sumi, col.lab = sumi, col.main = sumi)
pad <- function(v) range(v) + c(-0.15, 0.25) * diff(range(v))  # room for labels
plot(pca$x[, 1], pca$x[, 2], pch = 19, cex = 2, col = ifelse(group == "wagyu", ai, shu),
     xlim = pad(pca$x[, 1]), ylim = pad(pca$x[, 2]),
     xlab = paste0("PC1 (", share[1], "%)"), ylab = paste0("PC2 (", share[2], "%)"),
     main = "Samples on the first two principal components")
text(pca$x[, 1], pca$x[, 2], colnames(counts), pos = 3, cex = 0.8)
legend("bottomright", c("Wagyu", "Steppe"), pch = 19, col = c(ai, shu), bty = "n")
invisible(dev.off())

# Volcano: change (x) against evidence (y). A PNG keeps thousands of dots small.
png(file.path(fig_dir, "volcano.png"), width = 1400, height = 1000, res = 200, bg = kinari)
par(fg = sumi, col.axis = sumi, col.lab = sumi, col.main = sumi)
y <- -log10(out$padj)
col <- ifelse(sig & out$log2FoldChange > 0, ai, ifelse(sig, shu, adjustcolor(sumi, 0.25)))
plot(out$log2FoldChange, y, pch = 19, cex = 0.4, col = col,
     ylim = c(0, 1.12 * max(y, na.rm = TRUE)),
     xlab = "log2 fold change (Wagyu / Steppe)", ylab = "-log10 adjusted p-value",
     main = "Wagyu vs Chinese Red Steppes: muscle genes")
abline(h = -log10(0.05), lty = 2, col = sumi)
top <- head(which(sig & !grepl("^ENSBTAG", out$symbol)), 8)
text(out$log2FoldChange[top], y[top], out$symbol[top], pos = 3, cex = 0.6, font = 3)
legend("topleft", c("higher in Wagyu", "higher in Steppe"), pch = 19, col = c(ai, shu), bty = "n", cex = 0.8)
invisible(dev.off())
cat("Figures:", file.path(fig_dir, c("pca.png", "volcano.png")), "\n")
