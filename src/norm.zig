//! From Salmon's transcript estimates to a gene table: counts, CPM and TPM.
const std = @import("std");
const Io = std.Io;
const svg = @import("svg.zig");

pub const Gene = struct { id: []const u8, symbol: []const u8 };

/// Which gene each transcript belongs to, read from the Ensembl cDNA FASTA headers.
pub const GeneMap = struct {
    genes: std.ArrayList(Gene) = .empty,
    by_gene: std.StringHashMapUnmanaged(u32) = .empty,
    by_transcript: std.StringHashMapUnmanaged(u32) = .empty,

    /// ">ENSBTAT1.1 cdna ... gene:ENSBTAG1.2 ... gene_symbol:SCD description:..."
    pub fn addHeader(m: *GeneMap, arena: std.mem.Allocator, line: []const u8) !void {
        var words = std.mem.tokenizeScalar(u8, line[1..], ' ');
        const transcript = words.next() orelse return error.BadHeader;
        var gene: ?[]const u8 = null;
        var symbol: ?[]const u8 = null;
        while (words.next()) |w| {
            if (std.mem.startsWith(u8, w, "gene:")) gene = withoutVersion(w[5..]);
            if (std.mem.startsWith(u8, w, "gene_symbol:")) symbol = w[12..];
        }
        const id = gene orelse return error.BadHeader;
        const entry = try m.by_gene.getOrPut(arena, try arena.dupe(u8, id));
        if (!entry.found_existing) {
            entry.value_ptr.* = @intCast(m.genes.items.len);
            try m.genes.append(arena, .{ .id = entry.key_ptr.*, .symbol = try arena.dupe(u8, symbol orelse id) });
        }
        try m.by_transcript.put(arena, try arena.dupe(u8, transcript), entry.value_ptr.*);
    }

    pub fn load(m: *GeneMap, arena: std.mem.Allocator, fasta: *Io.Reader) !void {
        while (try fasta.takeDelimiter('\n')) |line| {
            if (line.len > 0 and line[0] == '>') try m.addHeader(arena, line);
        }
    }
};

fn withoutVersion(id: []const u8) []const u8 {
    return id[0 .. std.mem.findScalar(u8, id, '.') orelse id.len];
}

/// Genes x samples, stored row by row.
pub const Table = struct {
    genes: []const Gene,
    samples: []const []const u8,
    counts: []f64,
    tpm: []f64,

    pub fn init(arena: std.mem.Allocator, genes: []const Gene, samples: []const []const u8) !Table {
        const n = genes.len * samples.len;
        const t: Table = .{ .genes = genes, .samples = samples, .counts = try arena.alloc(f64, n), .tpm = try arena.alloc(f64, n) };
        @memset(t.counts, 0);
        @memset(t.tpm, 0);
        return t;
    }

    /// Adds one Salmon `quant.sf`: Name, Length, EffectiveLength, TPM, NumReads.
    pub fn addQuant(t: Table, map: *const GeneMap, sample: usize, quant: *Io.Reader) !void {
        _ = try quant.takeDelimiter('\n'); // header
        while (try quant.takeDelimiter('\n')) |line| {
            var cols = std.mem.splitScalar(u8, line, '\t');
            const name = cols.next() orelse continue;
            _ = cols.next();
            _ = cols.next();
            const tpm = try std.fmt.parseFloat(f64, cols.next() orelse return error.BadQuant);
            const reads = try std.fmt.parseFloat(f64, cols.next() orelse return error.BadQuant);
            const gene = map.by_transcript.get(name) orelse return error.UnknownTranscript;
            t.counts[gene * t.samples.len + sample] += reads;
            t.tpm[gene * t.samples.len + sample] += tpm;
        }
    }

    /// Counts per million: each sample's counts scaled to a total of 1,000,000.
    pub fn cpm(t: Table, arena: std.mem.Allocator) ![]f64 {
        const out = try arena.alloc(f64, t.counts.len);
        for (0..t.samples.len) |s| {
            var total: f64 = 0;
            for (0..t.genes.len) |g| total += t.counts[g * t.samples.len + s];
            for (0..t.genes.len) |g| {
                const i = g * t.samples.len + s;
                out[i] = if (total == 0) 0 else t.counts[i] / total * 1e6;
            }
        }
        return out;
    }

    pub fn write(t: Table, w: *Io.Writer, values: []const f64) !void {
        try w.writeAll("gene_id\tsymbol");
        for (t.samples) |s| try w.print("\t{s}", .{s});
        try w.writeAll("\n");
        for (t.genes, 0..) |g, i| {
            try w.print("{s}\t{s}", .{ g.id, g.symbol });
            for (values[i * t.samples.len ..][0..t.samples.len]) |v| try w.print("\t{d:.3}", .{v});
            try w.writeAll("\n");
        }
    }

    pub fn findSymbol(t: Table, symbol: []const u8) ?usize {
        for (t.genes, 0..) |g, i| if (std.mem.eql(u8, g.symbol, symbol)) return i;
        return null;
    }
};

/// Dot plot: log2(TPM + 1) of chosen genes, one colour per group.
pub fn writeGeneSvg(w: *Io.Writer, title: []const u8, t: Table, symbols: []const []const u8, groups: []const []const u8, group_of: []const usize) !void {
    var y_max: f64 = 1;
    for (symbols) |sym| {
        const g = t.findSymbol(sym) orelse continue;
        for (t.tpm[g * t.samples.len ..][0..t.samples.len]) |v| y_max = @max(y_max, @log2(v + 1));
    }
    const c: svg.Chart = .{ .w = w, .x_min = 0.5, .x_max = @as(f64, @floatFromInt(symbols.len)) + 0.5, .y_min = 0, .y_max = @ceil(y_max / 2) * 2 };
    try c.begin(title);
    for (symbols, 1..) |sym, x| {
        const g = t.findSymbol(sym) orelse {
            try w.print("<text x=\"{d:.1}\" y=\"{d:.1}\" text-anchor=\"middle\" font-style=\"italic\">{s}?</text>\n", .{ c.x(@floatFromInt(x)), c.y(0) + 16, sym });
            continue;
        };
        for (0..t.samples.len) |s| {
            const shift = (@as(f64, @floatFromInt(group_of[s])) - 0.5) * 0.3;
            const v = @log2(t.tpm[g * t.samples.len + s] + 1);
            try w.print("<circle cx=\"{d:.1}\" cy=\"{d:.1}\" r=\"4.5\" fill=\"{s}\" opacity=\"0.85\"/>\n", .{ c.x(@as(f64, @floatFromInt(x)) + shift), c.y(v), svg.series[group_of[s] % svg.series.len] });
        }
        try w.print("<text x=\"{d:.1}\" y=\"{d:.1}\" text-anchor=\"middle\" font-style=\"italic\">{s}</text>\n", .{ c.x(@floatFromInt(x)), c.y(0) + 16, sym });
    }
    for (groups, 0..) |name, i| try c.legend(i, name, svg.series[i % svg.series.len]);
    try c.axes("gene", "log2(TPM + 1)", 0, 2);
    try c.end();
}

test "gene map reads Ensembl headers" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    var m: GeneMap = .{};
    const fasta = ">T1.1 cdna x gene:G1.3 gene_biotype:protein_coding gene_symbol:SCD description:y\nACGT\n>T2.1 cdna x gene:G1.3\nGG\n>T3.2 cdna x gene:G2.1\nAA\n";
    var in: Io.Reader = .fixed(fasta);
    try m.load(arena.allocator(), &in);
    try std.testing.expectEqual(2, m.genes.items.len);
    try std.testing.expectEqualStrings("SCD", m.genes.items[0].symbol);
    try std.testing.expectEqualStrings("G2", m.genes.items[1].symbol); // no symbol: use the ID
    try std.testing.expectEqual(0, m.by_transcript.get("T2.1").?);
}

test "transcripts add up to genes; CPM sums to a million" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    var m: GeneMap = .{};
    var in: Io.Reader = .fixed(">T1 gene:G1\n>T2 gene:G1\n>T3 gene:G2\n");
    try m.load(a, &in);
    const t: Table = try .init(a, m.genes.items, &.{"s1"});
    var quant: Io.Reader = .fixed("Name\tLength\tEffectiveLength\tTPM\tNumReads\nT1\t100\t90\t100000\t10\nT2\t100\t90\t300000\t20\nT3\t100\t90\t600000\t70\n");
    try t.addQuant(&m, 0, &quant);
    try std.testing.expectEqual(30.0, t.counts[0]);
    try std.testing.expectEqual(400000.0, t.tpm[0]);
    const c = try t.cpm(a);
    try std.testing.expectEqual(300000.0, c[0]);
    try std.testing.expectEqual(700000.0, c[1]);
}
