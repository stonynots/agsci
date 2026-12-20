//! Read quality control: quality per position, GC content, and an SVG chart.
const std = @import("std");
const Io = std.Io;
const fastq = @import("fastq.zig");
const svg = @import("svg.zig");

/// Quality letters run from '!' (33) to '~' (126).
const n_letters = 94;

pub const Stats = struct {
    /// counts[pos][letter - 33]: how often each quality letter appears at each position.
    counts: [fastq.max_len][n_letters]u64 = @splat(@splat(0)),
    reads: u64 = 0,
    bases: u64 = 0,
    gc: u64 = 0,
    n: u64 = 0,
    max_len: usize = 0,
    min_letter: u8 = 255,

    pub fn add(s: *Stats, rec: fastq.Record) !void {
        s.reads += 1;
        s.bases += rec.seq.len;
        s.max_len = @max(s.max_len, rec.seq.len);
        for (rec.seq) |b| switch (b) {
            'G', 'C', 'g', 'c' => s.gc += 1,
            'N', 'n' => s.n += 1,
            else => {},
        };
        for (rec.qual, 0..) |q, pos| {
            if (q < 33 or q > 126) return error.BadQualityLetter;
            s.counts[pos][q - 33] += 1;
            s.min_letter = @min(s.min_letter, q);
        }
    }

    pub fn offset(s: *const Stats) u8 {
        return fastq.phredOffset(s.min_letter);
    }

    pub fn mean(s: *const Stats, pos: usize) f64 {
        var sum: f64 = 0;
        var total: f64 = 0;
        for (s.counts[pos], 33..) |c, letter| {
            if (c == 0) continue;
            const fc: f64 = @floatFromInt(c);
            sum += fc * @as(f64, @floatFromInt(letter - s.offset()));
            total += fc;
        }
        return if (total == 0) 0 else sum / total;
    }

    /// Quality at fraction `p` (0..1) of the bases at `pos`, e.g. 0.1 = 10th percentile.
    pub fn quantile(s: *const Stats, pos: usize, p: f64) f64 {
        var total: u64 = 0;
        for (s.counts[pos]) |c| total += c;
        const want: f64 = p * @as(f64, @floatFromInt(total));
        var seen: u64 = 0;
        for (s.counts[pos], 33..) |c, letter| {
            seen += c;
            if (c > 0 and @as(f64, @floatFromInt(seen)) >= want) return @floatFromInt(letter - s.offset());
        }
        return 0;
    }

    /// Share of bases with quality 30 or more (1 error in 1,000).
    pub fn q30(s: *const Stats) f64 {
        var good: u64 = 0;
        for (s.counts[0..s.max_len]) |row| {
            for (row, 33..) |c, letter| {
                if (letter >= s.offset() + 30) good += c;
            }
        }
        return ratio(good, s.bases);
    }

    pub fn gcPercent(s: *const Stats) f64 {
        return 100 * ratio(s.gc, s.bases - s.n);
    }
};

fn ratio(a: u64, b: u64) f64 {
    return if (b == 0) 0 else @as(f64, @floatFromInt(a)) / @as(f64, @floatFromInt(b));
}

pub fn readAll(s: *Stats, in: *Io.Reader, max_reads: u64) !void {
    var reads: fastq.Reader = .init(in);
    while (s.reads < max_reads) {
        const rec = try reads.next() orelse break;
        try s.add(rec);
    }
}

pub fn writeHeader(w: *Io.Writer) !void {
    try w.writeAll("file\treads\tlength\tgc_%\tq30_%\tphred\n");
}

pub fn writeRow(w: *Io.Writer, name: []const u8, s: *const Stats) !void {
    try w.print("{s}\t{d}\t{d}\t{d:.1}\t{d:.1}\t+{d}\n", .{ name, s.reads, s.max_len, s.gcPercent(), 100 * s.q30(), s.offset() });
}

/// Mean quality per position (line) with the 10th–90th percentile range (band), one series per file.
pub fn writeSvg(w: *Io.Writer, title: []const u8, names: []const []const u8, stats: []const *Stats) !void {
    var longest: usize = 1;
    for (stats) |s| longest = @max(longest, s.max_len);
    const c: svg.Chart = .{ .w = w, .x_min = 1, .x_max = @floatFromInt(longest), .y_min = 0, .y_max = 45 };
    try c.begin(title);
    try c.guide(30, "Q30");
    try c.guide(20, "Q20");
    for (stats, names, 0..) |s, name, i| {
        const color = svg.series[i % svg.series.len];
        var xs: [fastq.max_len]f64 = undefined;
        var mid: [fastq.max_len]f64 = undefined;
        var lo: [fastq.max_len]f64 = undefined;
        var hi: [fastq.max_len]f64 = undefined;
        for (0..s.max_len) |pos| {
            xs[pos] = @floatFromInt(pos + 1);
            mid[pos] = s.mean(pos);
            lo[pos] = s.quantile(pos, 0.1);
            hi[pos] = s.quantile(pos, 0.9);
        }
        const n = s.max_len;
        try c.band(xs[0..n], lo[0..n], hi[0..n], color);
        try c.line(xs[0..n], mid[0..n], color);
        try c.legend(i, name, color);
    }
    try c.axes("position in read (bases)", "quality (Phred)", @max(10, @floor(@as(f64, @floatFromInt(longest)) / 50) * 10), 10);
    try c.end();
}

test "stats on two Phred+33 reads" {
    const s = try std.testing.allocator.create(Stats);
    defer std.testing.allocator.destroy(s);
    s.* = .{};
    try s.add(.{ .name = "@a", .seq = "GCAT", .qual = "IIII" }); // Q40
    try s.add(.{ .name = "@b", .seq = "GGNN", .qual = "+++#" }); // Q10, Q10, Q10, Q2
    try std.testing.expectEqual(33, s.offset());
    try std.testing.expectEqual(25.0, s.mean(0));
    try std.testing.expectEqual(10.0, s.quantile(0, 0.5));
    try std.testing.expectEqual(40.0, s.quantile(0, 0.9));
    try std.testing.expectEqual(0.5, s.q30());
    try std.testing.expectApproxEqAbs(4.0 / 6.0 * 100, s.gcPercent(), 1e-9);
}

test "Phred+64 letters are read as Phred+64" {
    const s = try std.testing.allocator.create(Stats);
    defer std.testing.allocator.destroy(s);
    s.* = .{};
    try s.add(.{ .name = "@a", .seq = "AC", .qual = "jB" }); // Q42, Q2
    try std.testing.expectEqual(64, s.offset());
    try std.testing.expectEqual(42.0, s.mean(0));
    try std.testing.expectEqual(2.0, s.mean(1));
}
