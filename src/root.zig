//! agsci: small tools for learning RNA-seq and spatial transcriptomics.
const std = @import("std");
const Io = std.Io;

pub const version = "0.0.0";

/// Prints the list of commands. Takes any writer, so tests can capture it.
pub fn printUsage(w: *Io.Writer) Io.Writer.Error!void {
    try w.print(
        \\agsci {s}
        \\Usage: agsci <command>
        \\
        \\Commands:
        \\  help   show this message
        \\
    , .{version});
}

test "usage names the program and its version" {
    var buf: [256]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    try printUsage(&w);
    try std.testing.expect(std.mem.startsWith(u8, w.buffered(), "agsci " ++ version));
}
