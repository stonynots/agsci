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
