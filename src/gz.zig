//! Files that may be gzip-compressed (`.gz`), read and written as streams.
const std = @import("std");
const Io = std.Io;
const flate = std.compress.flate;

/// A file opened for reading; `.gz` files are decompressed on the fly.
/// Create with `open`; keep it in one place (it points into itself).
pub const Input = struct {
    file: Io.File,
    file_reader: Io.File.Reader,
    decompress: flate.Decompress,
    gz: bool,
    file_buf: [64 * 1024]u8,
    window: [flate.max_window_len]u8,

    pub fn open(gpa: std.mem.Allocator, io: Io, path: []const u8) !*Input {
        const self = try gpa.create(Input);
        errdefer gpa.destroy(self);
        self.file = try Io.Dir.cwd().openFile(io, path, .{});
        self.file_reader = self.file.reader(io, &self.file_buf);
        self.gz = std.mem.endsWith(u8, path, ".gz");
        if (self.gz) self.decompress = .init(&self.file_reader.interface, .gzip, &self.window);
        return self;
    }

    pub fn reader(self: *Input) *Io.Reader {
        return if (self.gz) &self.decompress.reader else &self.file_reader.interface;
    }

    pub fn close(self: *Input, gpa: std.mem.Allocator, io: Io) void {
        self.file.close(io);
        gpa.destroy(self);
    }
};

/// A file opened for writing; `.gz` files are compressed on the fly.
/// Call `finish` to flush everything to disk.
pub const Output = struct {
    file: Io.File,
    file_writer: Io.File.Writer,
    compress: flate.Compress,
    gz: bool,
    file_buf: [64 * 1024]u8,
    window: [flate.max_window_len]u8,

    pub fn create(gpa: std.mem.Allocator, io: Io, path: []const u8) !*Output {
        return open(gpa, io, path, std.mem.endsWith(u8, path, ".gz"));
    }

    /// Like `create`, but always gzip, whatever the name ends with (e.g. "x.fastq.gz.part").
    pub fn createGzip(gpa: std.mem.Allocator, io: Io, path: []const u8) !*Output {
        return open(gpa, io, path, true);
    }

    fn open(gpa: std.mem.Allocator, io: Io, path: []const u8, gzip: bool) !*Output {
        const self = try gpa.create(Output);
        errdefer gpa.destroy(self);
        self.file = try Io.Dir.cwd().createFile(io, path, .{});
        self.file_writer = self.file.writer(io, &self.file_buf);
        self.gz = gzip;
        if (self.gz) self.compress = try .init(&self.file_writer.interface, &self.window, .gzip, .fastest);
        return self;
    }

    pub fn writer(self: *Output) *Io.Writer {
        return if (self.gz) &self.compress.writer else &self.file_writer.interface;
    }

    pub fn finish(self: *Output, gpa: std.mem.Allocator, io: Io) !void {
        defer self.abort(gpa, io);
        if (self.gz) try self.compress.finish();
        try self.file_writer.interface.flush();
    }

    /// Closes the file without flushing; for when something went wrong.
    pub fn abort(self: *Output, gpa: std.mem.Allocator, io: Io) void {
        self.file.close(io);
        gpa.destroy(self);
    }
};

test "gzip round trip through a temporary folder" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const path = try std.fmt.allocPrint(gpa, ".zig-cache/tmp/{s}/t.txt.gz", .{tmp.sub_path});
    defer gpa.free(path);

    const out = try Output.create(gpa, io, path);
    try out.writer().writeAll("hello, yacht\n");
    try out.finish(gpa, io);

    const in = try Input.open(gpa, io, path);
    defer in.close(gpa, io);
    const got = try in.reader().takeDelimiter('\n');
    try std.testing.expectEqualStrings("hello, yacht", got.?);
}

test "createGzip compresses even when the name ends in .part" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    const out = try Output.createGzip(gpa, io, try std.fmt.bufPrint(&path_buf, ".zig-cache/tmp/{s}/t.gz.part", .{tmp.sub_path}));
    try out.writer().writeAll("hello\n");
    try out.finish(gpa, io);
    var magic: [2]u8 = undefined;
    _ = try tmp.dir.readFile(io, "t.gz.part", &magic);
    try std.testing.expectEqualSlices(u8, &.{ 0x1f, 0x8b }, &magic); // the gzip signature
}

var path_buf: [256]u8 = undefined;
