//! FASTQ: 4 lines per read: @name, sequence, +, quality.
const std = @import("std");
const Io = std.Io;

pub const max_len = 1024;

pub const Record = struct {
    name: []const u8,
    seq: []const u8,
    qual: []const u8,
};

/// Reads records one by one. Each record stays valid until the next call.
pub const Reader = struct {
    in: *Io.Reader,
    name_buf: [max_len]u8 = undefined,
    seq_buf: [max_len]u8 = undefined,
    qual_buf: [max_len]u8 = undefined,

    pub fn init(in: *Io.Reader) Reader {
        return .{ .in = in };
    }

    pub fn next(r: *Reader) !?Record {
        const name = try line(r.in, &r.name_buf) orelse return null;
        const seq = try line(r.in, &r.seq_buf) orelse return error.TruncatedFastq;
        var plus_buf: [max_len]u8 = undefined;
        const plus = try line(r.in, &plus_buf) orelse return error.TruncatedFastq;
        const qual = try line(r.in, &r.qual_buf) orelse return error.TruncatedFastq;
        if (name.len == 0 or name[0] != '@') return error.BadFastq;
        if (plus.len == 0 or plus[0] != '+') return error.BadFastq;
        if (seq.len != qual.len) return error.BadFastq;
        return .{ .name = name, .seq = seq, .qual = qual };
    }
};

fn line(in: *Io.Reader, buf: []u8) !?[]const u8 {
    const got = try in.takeDelimiter('\n') orelse return null;
    const s = std.mem.trimEnd(u8, got, "\r");
    if (s.len > buf.len) return error.LineTooLong;
    @memcpy(buf[0..s.len], s);
    return buf[0..s.len];
}

pub fn write(w: *Io.Writer, rec: Record) Io.Writer.Error!void {
    try w.print("{s}\n{s}\n+\n{s}\n", .{ rec.name, rec.seq, rec.qual });
}

/// Phred offset from the lowest quality letter seen (the FastQC rule):
/// below '@' (64) means Phred+33, the modern default; otherwise the old Phred+64.
pub fn phredOffset(min_qual_char: u8) u8 {
    return if (min_qual_char < 64) 33 else 64;
}

test "reads two records and stops" {
    const text = "@r1\nACGT\n+\nIIII\n@r2\r\nGG\r\n+\r\n#I\r\n";
    var in: Io.Reader = .fixed(text);
    var r: Reader = .init(&in);
    const a = (try r.next()).?;
    try std.testing.expectEqualStrings("ACGT", a.seq);
    const b = (try r.next()).?;
    try std.testing.expectEqualStrings("@r2", b.name);
    try std.testing.expectEqualStrings("#I", b.qual);
    try std.testing.expect(try r.next() == null);
}

test "rejects a quality line of the wrong length" {
    var in: Io.Reader = .fixed("@r1\nACGT\n+\nII\n");
    var r: Reader = .init(&in);
    try std.testing.expectError(error.BadFastq, r.next());
}

test "phred offset" {
    try std.testing.expectEqual(33, phredOffset('#')); // Q2 in Phred+33
    try std.testing.expectEqual(64, phredOffset('B')); // Q2 in Phred+64
}
