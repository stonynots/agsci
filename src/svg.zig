//! Tiny SVG charts in traditional Japanese colours (和色).
const std = @import("std");
const Io = std.Io;

pub const kinari = "#FBFAF5"; // 生成 unbleached silk: background
pub const sumi = "#595857"; // 墨 ink: text and axes
pub const ai = "#165E83"; // 藍 indigo: first series
pub const shu = "#EB6101"; // 朱 vermilion: second series, highlights
pub const enji = "#B94047"; // 臙脂 crimson: muscle
pub const zouge = "#F8F4E6"; // 象牙 ivory: fat, light fills
pub const series = [_][]const u8{ ai, shu, enji, sumi };

/// A plot area with linear x and y scales.
pub const Chart = struct {
    w: *Io.Writer,
    width: f64 = 640,
    height: f64 = 360,
    left: f64 = 56,
    right: f64 = 120,
    top: f64 = 44,
    bottom: f64 = 48,
    x_min: f64,
    x_max: f64,
    y_min: f64,
    y_max: f64,

    pub fn x(c: Chart, v: f64) f64 {
        return c.left + (v - c.x_min) / (c.x_max - c.x_min) * (c.width - c.left - c.right);
    }

    pub fn y(c: Chart, v: f64) f64 {
        return c.height - c.bottom - (v - c.y_min) / (c.y_max - c.y_min) * (c.height - c.top - c.bottom);
    }

    pub fn begin(c: Chart, title: []const u8) !void {
        try c.w.print(
            \\<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {d} {d}" font-family="Helvetica, 'Hiragino Sans', sans-serif" font-size="12" fill="{s}">
            \\<rect width="100%" height="100%" fill="{s}"/>
            \\<text x="{d}" y="24" font-size="15" font-weight="bold">{s}</text>
            \\
        , .{ c.width, c.height, sumi, kinari, c.left, title });
    }

    /// Axes with tick labels every `x_step` and `y_step` (an `x_step` of 0 means no x labels).
    pub fn axes(c: Chart, x_label: []const u8, y_label: []const u8, x_step: f64, y_step: f64) !void {
        const x0 = c.x(c.x_min);
        const y0 = c.y(c.y_min);
        try c.w.print("<path d=\"M{d:.1} {d:.1}V{d:.1}H{d:.1}\" stroke=\"{s}\" fill=\"none\"/>\n", .{ x0, c.y(c.y_max), y0, c.x(c.x_max), sumi });
        // Ticks sit on round numbers: 20, 40, 60, not 1, 21, 41.
        var v = if (x_step > 0) @ceil(c.x_min / x_step) * x_step else c.x_min;
        while (x_step > 0 and v <= c.x_max + 1e-9) : (v += x_step) {
            try c.w.print("<text x=\"{d:.1}\" y=\"{d:.1}\" text-anchor=\"middle\">{d}</text>\n", .{ c.x(v), y0 + 16, v });
        }
        v = c.y_min;
        while (v <= c.y_max + 1e-9) : (v += y_step) {
            try c.w.print("<text x=\"{d:.1}\" y=\"{d:.1}\" text-anchor=\"end\">{d}</text>\n", .{ x0 - 6, c.y(v) + 4, v });
        }
        try c.w.print("<text x=\"{d:.1}\" y=\"{d:.1}\" text-anchor=\"middle\">{s}</text>\n", .{ (x0 + c.x(c.x_max)) / 2, c.height - 10, x_label });
        try c.w.print("<text transform=\"translate(16 {d:.1}) rotate(-90)\" text-anchor=\"middle\">{s}</text>\n", .{ (y0 + c.y(c.y_max)) / 2, y_label });
    }

    /// A dashed horizontal guide line with a label at its right end.
    pub fn guide(c: Chart, v: f64, label: []const u8) !void {
        try c.w.print("<path d=\"M{d:.1} {d:.1}H{d:.1}\" stroke=\"{s}\" stroke-dasharray=\"4 4\" opacity=\"0.5\"/>\n", .{ c.x(c.x_min), c.y(v), c.x(c.x_max), sumi });
        try c.w.print("<text x=\"{d:.1}\" y=\"{d:.1}\" opacity=\"0.7\">{s}</text>\n", .{ c.x(c.x_max) + 4, c.y(v) + 4, label });
    }

    pub fn line(c: Chart, xs: []const f64, ys: []const f64, color: []const u8) !void {
        try c.w.print("<polyline fill=\"none\" stroke=\"{s}\" stroke-width=\"2\" points=\"", .{color});
        for (xs, ys) |a, b| try c.w.print("{d:.1},{d:.1} ", .{ c.x(a), c.y(b) });
        try c.w.writeAll("\"/>\n");
    }

    /// A shaded band between `lo` and `hi`.
    pub fn band(c: Chart, xs: []const f64, lo: []const f64, hi: []const f64, color: []const u8) !void {
        try c.w.print("<polygon fill=\"{s}\" opacity=\"0.15\" points=\"", .{color});
        for (xs, hi) |a, b| try c.w.print("{d:.1},{d:.1} ", .{ c.x(a), c.y(b) });
        var i = xs.len;
        while (i > 0) {
            i -= 1;
            try c.w.print("{d:.1},{d:.1} ", .{ c.x(xs[i]), c.y(lo[i]) });
        }
        try c.w.writeAll("\"/>\n");
    }

    /// One legend entry; `row` counts from 0.
    pub fn legend(c: Chart, row: usize, label: []const u8, color: []const u8) !void {
        const lx = c.x(c.x_max) + 12;
        const ly = c.top + 8 + @as(f64, @floatFromInt(row)) * 18;
        try c.w.print("<rect x=\"{d:.1}\" y=\"{d:.1}\" width=\"12\" height=\"4\" fill=\"{s}\"/>\n", .{ lx, ly - 4, color });
        try c.w.print("<text x=\"{d:.1}\" y=\"{d:.1}\">{s}</text>\n", .{ lx + 16, ly, label });
    }

    pub fn end(c: Chart) !void {
        try c.w.writeAll("</svg>\n");
    }
};

test "scales map the data range onto the plot area" {
    var buf: [16]u8 = undefined;
    var w: Io.Writer = .fixed(&buf);
    const c: Chart = .{ .w = &w, .x_min = 0, .x_max = 10, .y_min = 0, .y_max = 40 };
    try std.testing.expectEqual(c.left, c.x(0));
    try std.testing.expectEqual(c.width - c.right, c.x(10));
    try std.testing.expectEqual(c.top, c.y(40));
}
