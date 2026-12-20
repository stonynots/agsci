//! The commands behind `agsci <command>`.
const std = @import("std");
const Io = std.Io;
const catalog = @import("catalog.zig");
const fetch = @import("fetch.zig");
const gz = @import("gz.zig");
const qc = @import("qc.zig");
const trim = @import("trim.zig");
const fastq = @import("fastq.zig");
const serve = @import("serve.zig");
const norm = @import("norm.zig");

pub const Context = struct {
    gpa: std.mem.Allocator,
    arena: std.mem.Allocator,
    io: Io,
    out: *Io.Writer,
};

pub fn run(ctx: Context, cmd: []const u8, args: []const []const u8) !void {
    const eql = std.mem.eql;
    if (eql(u8, cmd, "help")) return error.Usage;
    if (eql(u8, cmd, "fetch")) return fetchCmd(ctx, args);
    if (eql(u8, cmd, "qc")) return qcCmd(ctx, args);
    if (eql(u8, cmd, "trim")) return trimCmd(ctx, args);
    if (eql(u8, cmd, "norm")) return normCmd(ctx, args);
    if (eql(u8, cmd, "serve")) return serve.run(ctx.gpa, ctx.io, option(args, "--dir", "docs"), try std.fmt.parseInt(u16, option(args, "--port", "8000"), 10), ctx.out);
    std.log.err("unknown command: {s}", .{cmd});
    return error.Usage;
}

/// Value after `--name`, or `default`.
pub fn option(args: []const []const u8, name: []const u8, default: []const u8) []const u8 {
    for (args, 0..) |a, i| {
        if (std.mem.eql(u8, a, name) and i + 1 < args.len) return args[i + 1];
    }
    return default;
}

/// The arguments that are not `--options` or their values.
pub fn positional(arena: std.mem.Allocator, args: []const []const u8) ![]const []const u8 {
    var list: std.ArrayList([]const u8) = .empty;
    var i: usize = 0;
    while (i < args.len) : (i += 1) {
        if (std.mem.startsWith(u8, args[i], "--")) {
            i += 1;
        } else try list.append(arena, args[i]);
    }
    return list.items;
}

/// agsci fetch <dataset> [--reads N] [--out data]
fn fetchCmd(ctx: Context, args: []const []const u8) !void {
    const pos = try positional(ctx.arena, args);
    if (pos.len != 1) return error.Usage;
    const n = try std.fmt.parseInt(u64, option(args, "--reads", "1000000"), 10);
    const out_dir = option(args, "--out", "data");

    const source = try Io.Dir.cwd().readFileAllocOptions(ctx.io, catalog.default_path, ctx.arena, .limited(1 << 20), .of(u8), 0);
    const sets = try catalog.parse(ctx.gpa, ctx.arena, source);
    const set = catalog.find(sets, pos[0]) orelse {
        std.log.err("no dataset named {s} in {s}", .{ pos[0], catalog.default_path });
        return error.Usage;
    };
    try Io.Dir.cwd().createDirPath(ctx.io, out_dir);

    var client: std.http.Client = .{ .allocator = ctx.gpa, .io = ctx.io };
    defer client.deinit();

    try ctx.out.print("{s} ({s}): {d} runs, first {d} reads each\n", .{ set.name, set.project, set.runs.len, n });
    try ctx.out.flush();
    for (set.runs) |r| {
        const urls = try retry(ctx.io, fetch.fastqUrls, .{ &client, ctx.arena, r.run });
        for (urls, 1..) |url, i| {
            const path = try std.fmt.allocPrint(ctx.arena, "{s}/{s}_{d}.fastq.gz", .{ out_dir, r.name, i });
            if (Io.Dir.cwd().access(ctx.io, path, .{})) {
                try ctx.out.print("  {s}: already here, skipped\n", .{path});
                continue;
            } else |_| {}
            const got = try retry(ctx.io, fetch.firstReads, .{ &client, ctx.gpa, ctx.io, url, path, n });
            try ctx.out.print("  {s} {s} -> {s}: {d} reads\n", .{ r.name, r.run, path, got });
            try ctx.out.flush();
        }
    }
}

/// agsci qc <reads.fastq.gz>... [--svg chart.svg] [--title text] [--reads N]
fn qcCmd(ctx: Context, args: []const []const u8) !void {
    const files = try positional(ctx.arena, args);
    if (files.len == 0) return error.Usage;
    const reads_arg = option(args, "--reads", "all");
    const max_reads = if (std.mem.eql(u8, reads_arg, "all")) std.math.maxInt(u64) else try std.fmt.parseInt(u64, reads_arg, 10);
    const names = try ctx.arena.alloc([]const u8, files.len);
    const stats = try ctx.arena.alloc(*qc.Stats, files.len);
    try qc.writeHeader(ctx.out);
    for (files, names, stats) |path, *name, *s| {
        name.* = baseName(path);
        s.* = try ctx.arena.create(qc.Stats);
        s.*.* = .{};
        const in = try gz.Input.open(ctx.gpa, ctx.io, path);
        defer in.close(ctx.gpa, ctx.io);
        try qc.readAll(s.*, in.reader(), max_reads);
        try qc.writeRow(ctx.out, name.*, s.*);
        try ctx.out.flush();
    }
    const svg_path = option(args, "--svg", "");
    if (svg_path.len == 0) return;
    const out = try gz.Output.create(ctx.gpa, ctx.io, svg_path);
    try qc.writeSvg(out.writer(), option(args, "--title", "Read quality"), names, stats);
    try out.finish(ctx.gpa, ctx.io);
    try ctx.out.print("chart: {s}\n", .{svg_path});
}

/// agsci trim <in_1> <in_2> <out_1> <out_2> [--quality 20] [--min-len 36]
fn trimCmd(ctx: Context, args: []const []const u8) !void {
    const paths = try positional(ctx.arena, args);
    if (paths.len != 4) return error.Usage;
    const opt: trim.Options = .{
        .quality = try std.fmt.parseInt(u8, option(args, "--quality", "20"), 10),
        .min_len = try std.fmt.parseInt(usize, option(args, "--min-len", "36"), 10),
    };
    const offset = try detectOffset(ctx, paths[0]);
    const in1 = try gz.Input.open(ctx.gpa, ctx.io, paths[0]);
    defer in1.close(ctx.gpa, ctx.io);
    const in2 = try gz.Input.open(ctx.gpa, ctx.io, paths[1]);
    defer in2.close(ctx.gpa, ctx.io);
    const out1 = try gz.Output.create(ctx.gpa, ctx.io, paths[2]);
    const out2 = try gz.Output.create(ctx.gpa, ctx.io, paths[3]);
    const c = try trim.pairs(in1.reader(), in2.reader(), out1.writer(), out2.writer(), offset, opt);
    try out1.finish(ctx.gpa, ctx.io);
    try out2.finish(ctx.gpa, ctx.io);
    try ctx.out.print("{s}: {d} of {d} pairs kept ({d:.1}%), {d:.1}% of bases kept, Phred+{d} -> Phred+33\n", .{
        baseName(paths[0]),                                                                         c.pairs_kept,                                                                               c.pairs_in,
        100 * @as(f64, @floatFromInt(c.pairs_kept)) / @as(f64, @floatFromInt(@max(c.pairs_in, 1))), 100 * @as(f64, @floatFromInt(c.bases_kept)) / @as(f64, @floatFromInt(@max(c.bases_in, 1))), offset,
    });
}

/// Looks at the first 10,000 reads to tell Phred+33 from Phred+64.
fn detectOffset(ctx: Context, path: []const u8) !u8 {
    const in = try gz.Input.open(ctx.gpa, ctx.io, path);
    defer in.close(ctx.gpa, ctx.io);
    var reads: fastq.Reader = .init(in.reader());
    var min_letter: u8 = 255;
    var n: usize = 0;
    while (n < 10_000) : (n += 1) {
        const rec = try reads.next() orelse break;
        for (rec.qual) |q| min_letter = @min(min_letter, q);
    }
    return fastq.phredOffset(min_letter);
}

/// agsci norm --ref <cdna.fa.gz> <salmon/sample/quant.sf>... [--out results]
///            [--genes SCD,FASN --svg chart.svg --title text]
fn normCmd(ctx: Context, args: []const []const u8) !void {
    const quants = try positional(ctx.arena, args);
    const ref = option(args, "--ref", "");
    if (quants.len == 0 or ref.len == 0) return error.Usage;
    var map: norm.GeneMap = .{};
    {
        const in = try gz.Input.open(ctx.gpa, ctx.io, ref);
        defer in.close(ctx.gpa, ctx.io);
        try map.load(ctx.arena, in.reader());
    }
    const samples = try ctx.arena.alloc([]const u8, quants.len);
    for (quants, samples) |q, *s| s.* = folderName(q);
    const table: norm.Table = try .init(ctx.arena, map.genes.items, samples);
    for (quants, 0..) |q, i| {
        const in = try gz.Input.open(ctx.gpa, ctx.io, q);
        defer in.close(ctx.gpa, ctx.io);
        try table.addQuant(&map, i, in.reader());
    }
    const out_dir = option(args, "--out", "results");
    try Io.Dir.cwd().createDirPath(ctx.io, out_dir);
    const tables = [_]struct { name: []const u8, values: []const f64 }{
        .{ .name = "counts", .values = table.counts },
        .{ .name = "cpm", .values = try table.cpm(ctx.arena) },
        .{ .name = "tpm", .values = table.tpm },
    };
    for (tables) |t| {
        const path = try std.fmt.allocPrint(ctx.arena, "{s}/{s}.tsv", .{ out_dir, t.name });
        const out = try gz.Output.create(ctx.gpa, ctx.io, path);
        try table.write(out.writer(), t.values);
        try out.finish(ctx.gpa, ctx.io);
        try ctx.out.print("{s}: {d} genes x {d} samples\n", .{ path, table.genes.len, samples.len });
    }
    const svg_path = option(args, "--svg", "");
    if (svg_path.len == 0) return;
    var symbols: std.ArrayList([]const u8) = .empty;
    var it = std.mem.tokenizeScalar(u8, option(args, "--genes", "SCD,FASN"), ',');
    while (it.next()) |sym| try symbols.append(ctx.arena, sym);
    var groups: std.ArrayList([]const u8) = .empty;
    const group_of = try ctx.arena.alloc(usize, samples.len);
    for (samples, group_of) |s, *g| g.* = try indexOrAppend(ctx.arena, &groups, catalog.group(s));
    const out = try gz.Output.create(ctx.gpa, ctx.io, svg_path);
    try norm.writeGeneSvg(out.writer(), option(args, "--title", "Gene activity"), table, symbols.items, groups.items, group_of);
    try out.finish(ctx.gpa, ctx.io);
    try ctx.out.print("chart: {s}\n", .{svg_path});
}

fn indexOrAppend(arena: std.mem.Allocator, list: *std.ArrayList([]const u8), item: []const u8) !usize {
    for (list.items, 0..) |x, i| if (std.mem.eql(u8, x, item)) return i;
    try list.append(arena, item);
    return list.items.len - 1;
}

/// "results/salmon/wagyu_1/quant.sf" -> "wagyu_1"
pub fn folderName(path: []const u8) []const u8 {
    const end = std.mem.findScalarLast(u8, path, '/') orelse return path;
    const start = if (std.mem.findScalarLast(u8, path[0..end], '/')) |i| i + 1 else 0;
    return path[start..end];
}

/// "data/wagyu_1_1.fastq.gz" -> "wagyu_1_1"
pub fn baseName(path: []const u8) []const u8 {
    const start = if (std.mem.findScalarLast(u8, path, '/')) |i| i + 1 else 0;
    const name = path[start..];
    const end = std.mem.find(u8, name, ".f") orelse name.len;
    return name[0..end];
}

/// Calls `f` up to 5 times: ENA's servers sometimes drop a connection.
fn retry(io: Io, comptime f: anytype, args: anytype) @typeInfo(@TypeOf(f)).@"fn".return_type.? {
    var tries: u8 = 1;
    while (true) : (tries += 1) {
        return @call(.auto, f, args) catch |err| {
            if (tries == 5) return err;
            std.log.warn("{t}, trying again", .{err});
            try io.sleep(.fromSeconds(5), .awake);
            continue;
        };
    }
}

test "options and positional arguments" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const args: []const []const u8 = &.{ "wagyu", "--reads", "10", "extra" };
    try std.testing.expectEqualStrings("10", option(args, "--reads", "5"));
    try std.testing.expectEqualStrings("data", option(args, "--out", "data"));
    const pos = try positional(arena.allocator(), args);
    try std.testing.expectEqual(2, pos.len);
    try std.testing.expectEqualStrings("extra", pos[1]);
}

test "folder name is the sample name" {
    try std.testing.expectEqualStrings("wagyu_1", folderName("results/salmon/wagyu_1/quant.sf"));
    try std.testing.expectEqualStrings("s", folderName("s/quant.sf"));
}

test "base name drops the folder and the FASTQ extension" {
    try std.testing.expectEqualStrings("wagyu_1_1", baseName("data/wagyu_1_1.fastq.gz"));
    try std.testing.expectEqualStrings("x", baseName("x.fq"));
}
