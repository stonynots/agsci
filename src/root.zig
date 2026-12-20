//! agsci: small tools for learning RNA-seq and spatial transcriptomics.
const std = @import("std");
const Io = std.Io;

pub const fastq = @import("fastq.zig");
pub const gz = @import("gz.zig");
pub const catalog = @import("catalog.zig");
pub const fetch = @import("fetch.zig");
pub const cli = @import("cli.zig");
pub const qc = @import("qc.zig");
pub const svg = @import("svg.zig");
pub const trim = @import("trim.zig");
pub const serve = @import("serve.zig");
pub const norm = @import("norm.zig");

pub const version = "0.1.0";

/// Prints the list of commands. Takes any writer, so tests can capture it.
pub fn printUsage(w: *Io.Writer) Io.Writer.Error!void {
    try w.print(
        \\agsci {s}
        \\Usage: agsci <command> [options]
        \\
        \\Commands:
        \\  fetch <dataset> [--reads N] [--out data]
        \\        download the first N read pairs of each run in data/sources.zon
        \\  qc <reads.fastq.gz>... [--svg chart.svg] [--title text]
        \\        quality per position, GC and Q30; optional SVG chart
        \\  trim <in_1> <in_2> <out_1> <out_2> [--quality 20] [--min-len 36]
        \\        cut poor-quality 3' ends of paired reads
        \\  norm --ref <cdna.fa.gz> <quant.sf>... [--out results] [--genes A,B --svg chart.svg]
        \\        Salmon transcripts -> gene counts, CPM and TPM
        \\  serve [--dir docs] [--port 8000]
        \\        preview the website on this computer
        \\  help  show this message
        \\
    , .{version});
}

test "usage names the program and its version" {
    var buf: [1024]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try printUsage(&w);
    try std.testing.expect(std.mem.startsWith(u8, w.buffered(), "agsci " ++ version));
}

test {
    std.testing.refAllDecls(@This());
}
