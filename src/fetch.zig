//! Fetch reads from ENA: ask for the file links, then stream each gzip file
//! and keep only its first N reads, so we subsample while downloading.
const std = @import("std");
const Io = std.Io;
const http = std.http;
const flate = std.compress.flate;
const fastq = @import("fastq.zig");
const gz = @import("gz.zig");

/// Asks ENA for a run's FASTQ links (one per read direction).
pub fn fastqUrls(client: *http.Client, arena: std.mem.Allocator, run: []const u8) ![]const []const u8 {
    const url = try std.fmt.allocPrint(arena, "https://www.ebi.ac.uk/ena/portal/api/filereport" ++
        "?accession={s}&result=read_run&fields=fastq_ftp&format=tsv", .{run});
    var body: Io.Writer.Allocating = .init(arena);
    const res = try client.fetch(.{ .location = .{ .url = url }, .response_writer = &body.writer, .keep_alive = false });
    if (res.status != .ok) return error.EnaRequestFailed;
    return parseFileReport(arena, body.written());
}

/// The report is a header line, then "run<TAB>link1;link2".
/// ENA's file server answers HTTPS with 403, so the links get http://.
pub fn parseFileReport(arena: std.mem.Allocator, text: []const u8) ![]const []const u8 {
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    _ = lines.next() orelse return error.EmptyReport;
    const row = lines.next() orelse return error.RunNotFound;
    var cols = std.mem.splitScalar(u8, std.mem.trimEnd(u8, row, "\r"), '\t');
    _ = cols.next();
    const links = cols.next() orelse return error.RunNotFound;
    var urls: std.ArrayList([]const u8) = .empty;
    var it = std.mem.tokenizeScalar(u8, links, ';');
    while (it.next()) |link| try urls.append(arena, try std.fmt.allocPrint(arena, "http://{s}", .{link}));
    return urls.items;
}

/// Streams the gzip FASTQ at `url` and writes its first `n` reads to `out_path`.
/// Writes to `out_path.part` first and renames it at the end, so a broken
/// download never looks finished. Returns how many reads were written.
pub fn firstReads(client: *http.Client, gpa: std.mem.Allocator, io: Io, url: []const u8, out_path: []const u8, n: u64) !u64 {
    var part_buf: [1024]u8 = undefined;
    const part = try std.fmt.bufPrint(&part_buf, "{s}.part", .{out_path});
    const count = try download(client, gpa, io, url, part, n);
    try Io.Dir.cwd().rename(part, Io.Dir.cwd(), out_path, io);
    return count;
}

fn download(client: *http.Client, gpa: std.mem.Allocator, io: Io, url: []const u8, out_path: []const u8, n: u64) !u64 {
    var req = try client.request(.GET, try std.Uri.parse(url), .{ .keep_alive = false });
    defer req.deinit();
    try req.sendBodiless();
    var redirect_buf: [8 * 1024]u8 = undefined;
    var response = try req.receiveHead(&redirect_buf);
    if (response.head.status != .ok) return error.DownloadFailed;

    const transfer_buf = try gpa.alloc(u8, 64 * 1024);
    defer gpa.free(transfer_buf);
    const window = try gpa.alloc(u8, flate.max_window_len);
    defer gpa.free(window);
    var unzip: flate.Decompress = .init(response.reader(transfer_buf), .gzip, window);
    var reads: fastq.Reader = .init(&unzip.reader);

    const out = try gz.Output.createGzip(gpa, io, out_path);
    const count = copyReads(&reads, out.writer(), n) catch |err| {
        out.abort(gpa, io);
        return err;
    };
    try out.finish(gpa, io);
    return count;
}

fn copyReads(reads: *fastq.Reader, w: *Io.Writer, n: u64) !u64 {
    var count: u64 = 0;
    while (count < n) : (count += 1) {
        const rec = try reads.next() orelse break;
        try fastq.write(w, rec);
    }
    return count;
}

test "parse an ENA file report" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const report = "run_accession\tfastq_ftp\nSRR1\tftp.x.org/a_1.fastq.gz;ftp.x.org/a_2.fastq.gz\n";
    const urls = try parseFileReport(arena.allocator(), report);
    try std.testing.expectEqual(2, urls.len);
    try std.testing.expectEqualStrings("http://ftp.x.org/a_2.fastq.gz", urls[1]);
}
