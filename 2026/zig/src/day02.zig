const std = @import("std");

const Color = enum(u8) {
    RED = 0,
    ORANGE = 1,
    YELLOW = 2,
    GREEN = 3,
    BLUE = 4,
    VIOLET = 5,

    pub fn fromU8(char: u8) !Color {
        return switch (char) {
            'r' => .RED,
            'o' => .ORANGE,
            'y' => .YELLOW,
            'g' => .GREEN,
            'b' => .BLUE,
            'v' => .VIOLET,
            else => error.InvalidColor,
        };
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();

    var file = try cwd.openFile(io, "inputs/2.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    const color_count: u32 = 6;
    var current: u32 = 0;
    var part1_steps: u32 = 0;
    var color_counts: [color_count]u16 = @splat(0);

    while (reader.takeByte() catch null) |char| {
        if (char == '\n')
            break;
        const next: u32 = @intCast(@backingInt(try Color.fromU8(char)));
        color_counts[next] += 1;
        part1_steps += (next + color_count - 1 - current) % 6 + 1;
        current = next;
    }

    std.debug.print("part 1: {d}\n", .{part1_steps});

    var part2_steps: u32 = 0;
    current = 0;
    var next = current;

    while (color_counts[next] == 0) {
        next = (next + 5) % 6;

        if (next == current) break;
    }

    part2_steps += (next + color_count - 1 - current) % 6 + 1;

    while (color_counts[current] != 0) out: {
        color_counts[current] -= 1;
        next = current;

        while (color_counts[next] == 0) {
            next = (next + 5) % 6;

            if (next == current) break :out;
        }

        part2_steps += (next + color_count - 1 - current) % 6 + 1;
        current = next;
    }

    std.debug.print("part 2: {d}\n", .{part2_steps});
}
