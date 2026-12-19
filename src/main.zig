const std = @import("std");
const Io = std.Io;
const agsci = @import("agsci");

pub fn main(init: std.process.Init) !void {
    var buf: [1024]u8 = undefined;
    var stdout: Io.File.Writer = .init(.stdout(), init.io, &buf);
    const out = &stdout.interface;

    // Only `help` for now; S6 adds `qc`.
    try agsci.printUsage(out);
    try out.flush();
}
