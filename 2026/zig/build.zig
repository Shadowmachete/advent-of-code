const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const selected_day = b.option(
        []const u8,
        "day",
        "Which day to run (e.g. day01)",
    ) orelse "day01";

    const days = [_][]const u8{
        "day01",
        "day02",
        "day03",
        "day04",
        "day05",
        "day06",
        "day07",
        "day07_rref",
        "day08",
        "day09",
        "day10",
        "day11",
        "day12",
    };

    var selected_exe: ?*std.Build.Step.Compile = null;

    for (days) |day| {
        const exe = b.addExecutable(.{ .name = day, .root_module = b.createModule(.{
            .root_source_file = b.path(b.fmt("src/{s}.zig", .{day})),
            .target = target,
            .optimize = optimize,
        }) });

        b.installArtifact(exe);

        if (std.mem.eql(u8, day, selected_day)) {
            selected_exe = exe;
        }
    }

    const exe = selected_exe orelse
        @panic("Invalid day specified");
    const run_step = b.step("run", "Run selected day");

    const run_cmd = b.addRunArtifact(exe);
    run_step.dependOn(&run_cmd.step);

    run_cmd.step.dependOn(b.getInstallStep());

    run_cmd.addPassthruArgs();
}
