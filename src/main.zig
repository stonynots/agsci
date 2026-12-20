const std = @import("std");
const Io = std.Io;
const agsci = @import("agsci");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    var buf: [4096]u8 = undefined;
    // Streaming: append where the shell left off, so `agsci ... >> log` never
    // overwrites the start of a log file.
    var stdout: Io.File.Writer = .initStreaming(.stdout(), init.io, &buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    const cmd = if (args.len > 1) args[1] else "help";
    const rest = if (args.len > 2) args[2..] else &.{};
    const ctx: agsci.cli.Context = .{ .gpa = init.gpa, .arena = arena, .io = init.io, .out = out };

    agsci.cli.run(ctx, cmd, rest) catch |err| switch (err) {
        error.Usage => {
            try agsci.printUsage(out);
            std.process.exit(2);
        },
        else => return err,
    };
}
