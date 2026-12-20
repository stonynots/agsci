//! The data catalogue: `data/sources.zon` lists each dataset and its sequencing runs.
const std = @import("std");

pub const Run = struct {
    /// Our short name, e.g. "wagyu_1"; the part before "_" is the group.
    name: []const u8,
    /// The run accession at ENA/SRA, e.g. "SRR13107018".
    run: []const u8,
};

pub const Dataset = struct {
    name: []const u8,
    title: []const u8,
    geo: []const u8 = "",
    project: []const u8,
    runs: []const Run,
};

pub const default_path = "data/sources.zon";

pub fn parse(gpa: std.mem.Allocator, arena: std.mem.Allocator, source: [:0]const u8) ![]const Dataset {
    var diag: std.zon.parse.Diagnostics = undefined;
    return std.zon.parse.fromSlice([]const Dataset, .{
        .gpa = gpa,
        .arena = arena,
        .source = source,
        .diagnostics = &diag,
    }) catch |err| {
        if (err == error.ParseZon) diag.log(default_path);
        return err;
    };
}

pub fn find(datasets: []const Dataset, name: []const u8) ?Dataset {
    for (datasets) |d| if (std.mem.eql(u8, d.name, name)) return d;
    return null;
}

/// "wagyu_1" -> "wagyu"
pub fn group(run_name: []const u8) []const u8 {
    const end = std.mem.findScalar(u8, run_name, '_') orelse run_name.len;
    return run_name[0..end];
}

test "parse a small catalogue" {
    const gpa = std.testing.allocator;
    var arena: std.heap.ArenaAllocator = .init(gpa);
    defer arena.deinit();
    const src =
        \\.{ .{ .name = "demo", .title = "Demo", .project = "PRJNA1",
        \\      .runs = .{ .{ .name = "wagyu_1", .run = "SRR1" } } } }
    ;
    const sets = try parse(gpa, arena.allocator(), src);
    const d = find(sets, "demo").?;
    try std.testing.expectEqualStrings("SRR1", d.runs[0].run);
    try std.testing.expectEqualStrings("wagyu", group(d.runs[0].name));
}
