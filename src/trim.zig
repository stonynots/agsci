//! Quality trimming for paired reads: cut the poor-quality 3' end of each read,
//! drop the pair if either read gets too short, and write Phred+33.
const std = @import("std");
const Io = std.Io;
const fastq = @import("fastq.zig");

pub const Options = struct {
    /// Trim bases below this quality from the 3' end.
    quality: u8 = 20,
    /// Drop a pair if either read is shorter than this after trimming.
    min_len: usize = 36,
};

/// Where to cut so the 3' end has the smallest sum of (quality - cutoff).
/// This is the rule from BWA, also used by cutadapt `-q`.
pub fn cutPoint(qual: []const u8, offset: u8, cutoff: u8) usize {
    var sum: i32 = 0;
    var min_sum: i32 = 0;
    var cut = qual.len;
    var i = qual.len;
    while (i > 0) {
        i -= 1;
        sum += @as(i32, qual[i]) - offset - cutoff;
        if (sum > 0) break;
        if (sum < min_sum) {
            min_sum = sum;
            cut = i;
        }
    }
    return cut;
}

/// Rewrites quality letters from `offset` to Phred+33, in place.
pub fn toPhred33(qual: []u8, offset: u8) void {
    for (qual) |*q| q.* = q.* - offset + 33;
}

pub const Counts = struct {
    pairs_in: u64 = 0,
    pairs_kept: u64 = 0,
    bases_in: u64 = 0,
    bases_kept: u64 = 0,
};

/// Trims pairs from `in1`/`in2` into `out1`/`out2`.
pub fn pairs(in1: *Io.Reader, in2: *Io.Reader, out1: *Io.Writer, out2: *Io.Writer, offset: u8, opt: Options) !Counts {
    var r1: fastq.Reader = .init(in1);
    var r2: fastq.Reader = .init(in2);
    var counts: Counts = .{};
    while (try r1.next()) |a| {
        const b = try r2.next() orelse return error.UnpairedReads;
        counts.pairs_in += 1;
        counts.bases_in += a.seq.len + b.seq.len;
        const cut_a = cutPoint(a.qual, offset, opt.quality);
        const cut_b = cutPoint(b.qual, offset, opt.quality);
        if (cut_a < opt.min_len or cut_b < opt.min_len) continue;
        counts.pairs_kept += 1;
        counts.bases_kept += cut_a + cut_b;
        try writeTrimmed(out1, &r1, a, cut_a, offset);
        try writeTrimmed(out2, &r2, b, cut_b, offset);
    }
    if (try r2.next() != null) return error.UnpairedReads;
    return counts;
}

fn writeTrimmed(w: *Io.Writer, r: *fastq.Reader, rec: fastq.Record, cut: usize, offset: u8) !void {
    const qual = r.qual_buf[0..cut];
    toPhred33(qual, offset);
    try fastq.write(w, .{ .name = rec.name, .seq = rec.seq[0..cut], .qual = qual });
}

test "cut point: the cutadapt example" {
    // Qualities 42 40 26 27 8 7 11 4 2 3 with cutoff 10 keep the first 4 bases.
    const q = [_]u8{ 42, 40, 26, 27, 8, 7, 11, 4, 2, 3 };
    var letters: [q.len]u8 = undefined;
    for (q, &letters) |v, *l| l.* = v + 33;
    try std.testing.expectEqual(4, cutPoint(&letters, 33, 10));
}

test "cut point keeps a good read whole" {
    try std.testing.expectEqual(4, cutPoint("IIII", 33, 20));
    try std.testing.expectEqual(0, cutPoint("####", 33, 20));
}

test "pairs: trims, drops short pairs, converts Phred+64" {
    const a = "@p1/1\nACGTACGT\n+\njjjjjjBB\n@p2/1\nACGT\n+\nBBBB\n";
    const b = "@p1/2\nTTTTGGGG\n+\njjjjjjjj\n@p2/2\nGGGG\n+\njjjj\n";
    var in1: Io.Reader = .fixed(a);
    var in2: Io.Reader = .fixed(b);
    var buf1: [256]u8 = undefined;
    var buf2: [256]u8 = undefined;
    var out1: Io.Writer = .fixed(&buf1);
    var out2: Io.Writer = .fixed(&buf2);
    const c = try pairs(&in1, &in2, &out1, &out2, 64, .{ .quality = 20, .min_len = 4 });
    try std.testing.expectEqual(2, c.pairs_in);
    try std.testing.expectEqual(1, c.pairs_kept);
    try std.testing.expectEqualStrings("@p1/1\nACGTAC\n+\nKKKKKK\n", out1.buffered());
    try std.testing.expectEqualStrings("@p1/2\nTTTTGGGG\n+\nKKKKKKKK\n", out2.buffered());
}
