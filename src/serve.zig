//! A tiny web server to preview `docs/` on this computer: `agsci serve`.
//! It only listens on 127.0.0.1, so nobody else on the network can see it.
const std = @import("std");
const Io = std.Io;

pub fn mimeType(path: []const u8) []const u8 {
    const types = [_][2][]const u8{
        .{ ".html", "text/html; charset=utf-8" },
        .{ ".css", "text/css" },
        .{ ".js", "text/javascript" },
        .{ ".svg", "image/svg+xml" },
        .{ ".png", "image/png" },
        .{ ".jpg", "image/jpeg" },
        .{ ".wasm", "application/wasm" },
        .{ ".json", "application/json" },
        .{ ".md", "text/plain; charset=utf-8" },
    };
    for (types) |t| if (std.mem.endsWith(u8, path, t[0])) return t[1];
    return "application/octet-stream";
}

/// "/learn/?x=1" -> "learn/index.html". Returns null for paths that try to leave the folder.
pub fn resolve(target: []const u8, buf: []u8) ?[]const u8 {
    const path = target[0 .. std.mem.findScalar(u8, target, '?') orelse target.len];
    if (path.len == 0 or path[0] != '/') return null;
    if (std.mem.find(u8, path, "..") != null) return null;
    const rel = path[1..];
    const index = if (rel.len == 0 or rel[rel.len - 1] == '/') "index.html" else "";
    return std.fmt.bufPrint(buf, "{s}{s}", .{ rel, index }) catch null;
}

pub fn run(gpa: std.mem.Allocator, io: Io, root: []const u8, port: u16, out: *Io.Writer) !void {
    var dir = try Io.Dir.cwd().openDir(io, root, .{});
    defer dir.close(io);
    const address = try Io.net.IpAddress.parse("127.0.0.1", port);
    var server = try address.listen(io, .{ .reuse_address = true });
    defer server.deinit(io);
    try out.print("Serving {s}/ at http://localhost:{d}/  (Ctrl+C stops)\n", .{ root, port });
    try out.flush();
    while (true) {
        const stream = try server.accept(io);
        handle(gpa, io, dir, stream) catch |err| std.log.warn("request failed: {t}", .{err});
    }
}

fn handle(gpa: std.mem.Allocator, io: Io, dir: Io.Dir, stream: Io.net.Stream) !void {
    defer stream.close(io);
    var in_buf: [8 * 1024]u8 = undefined;
    var out_buf: [8 * 1024]u8 = undefined;
    var reader = stream.reader(io, &in_buf);
    var writer = stream.writer(io, &out_buf);
    var http: std.http.Server = .init(&reader.interface, &writer.interface);
    var req = try http.receiveHead();

    var path_buf: [1024]u8 = undefined;
    const path = resolve(req.head.target, &path_buf) orelse
        return req.respond("bad path\n", .{ .status = .bad_request, .keep_alive = false });
    const file = try readPage(gpa, io, dir, path) orelse
        return req.respond("not found\n", .{ .status = .not_found, .keep_alive = false });
    defer gpa.free(file.body);
    try req.respond(file.body, .{
        .keep_alive = false,
        .extra_headers = &.{.{ .name = "content-type", .value = file.mime }},
    });
}

const Page = struct { mime: []const u8, body: []u8 };

/// Reads `path`; for a missing "x.html", falls back to "x.md" (GitHub Pages turns it into HTML).
fn readPage(gpa: std.mem.Allocator, io: Io, dir: Io.Dir, path: []const u8) !?Page {
    if (read(gpa, io, dir, path)) |body| return .{ .mime = mimeType(path), .body = body };
    if (!std.mem.endsWith(u8, path, ".html")) return null;
    var md_buf: [1024]u8 = undefined;
    const md = try std.fmt.bufPrint(&md_buf, "{s}.md", .{path[0 .. path.len - 5]});
    const body = read(gpa, io, dir, md) orelse return null;
    return .{ .mime = mimeType(md), .body = body };
}

fn read(gpa: std.mem.Allocator, io: Io, dir: Io.Dir, path: []const u8) ?[]u8 {
    return dir.readFileAlloc(io, path, gpa, .limited(64 << 20)) catch null;
}

test "resolve maps URLs to files and blocks escapes" {
    var buf: [64]u8 = undefined;
    try std.testing.expectEqualStrings("index.html", resolve("/", &buf).?);
    try std.testing.expectEqualStrings("learn/index.html", resolve("/learn/?x=1", &buf).?);
    try std.testing.expectEqualStrings("figures/qc.svg", resolve("/figures/qc.svg", &buf).?);
    try std.testing.expect(resolve("/../secret", &buf) == null);
}

test "mime types" {
    try std.testing.expectEqualStrings("image/svg+xml", mimeType("a/b.svg"));
    try std.testing.expectEqualStrings("application/octet-stream", mimeType("x.bin"));
}
