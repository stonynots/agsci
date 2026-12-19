const std = @import("std");

// `zig build` reads this file to learn what to build.
// It describes steps (build, run, test); it does not build anything itself.
pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // The library: our tools live in src/root.zig and the files it imports.
    const mod = b.addModule("agsci", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
    });

    // The command-line program: src/main.zig.
    const exe = b.addExecutable(.{
        .name = "agsci",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "agsci", .module = mod }},
        }),
    });
    b.installArtifact(exe);

    // `zig build run -- <command>`
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
    b.step("run", "Run the CLI").dependOn(&run_cmd.step);

    // `zig build test` runs every `test` block in both modules.
    const test_step = b.step("test", "Run the tests");
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = mod })).step);
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = exe.root_module })).step);
}
