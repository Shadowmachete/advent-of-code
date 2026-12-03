const std = @import("std");

var n_col: usize = 0;

pub fn pos_hash(row: usize, col: usize) usize {
    return row * n_col + col;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var file = try cwd.openFile(io, "inputs/3.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    var pos_bs: std.bit_set.Dynamic = try .initEmpty(allocator, 1);
    defer pos_bs.deinit(allocator);

    var n_row: usize = 0;

    while (try reader.takeDelimiter('\n')) |line| : (n_row += 1) {
        n_col = line.len;
        if (n_col * n_col >= pos_bs.bit_length) {
            try pos_bs.resize(allocator, n_col * n_col, false);
        }
        for (line, 0..) |char, col| {
            if (char == '#') {
                const hash = pos_hash(n_row, col);
                pos_bs.set(hash);
            }
        }
    }

    var part_1: u32 = 0;
    var part_2: u32 = 0;

    for (0..n_row) |r1| {
        for (0..n_col) |c1| {
            if (!pos_bs.isSet(pos_hash(r1, c1))) continue;

            for (c1 + 1..n_col) |c2| {
                if (!pos_bs.isSet(pos_hash(r1, c2))) continue;
                if (r1 + c2 - c1 >= n_row) continue;

                const r2 = r1 + c2 - c1;

                const bottom_left_set = pos_bs.isSet(pos_hash(r2, c1));
                const bottom_right_set = pos_bs.isSet(pos_hash(r2, c2));

                if (bottom_left_set and bottom_right_set)
                    part_1 += 1;
            }

            for (1..n_row - r1) |dr| {
                for (1..n_col - c1) |dc| {
                    if (!pos_bs.isSet(pos_hash(r1 + dr, c1 + dc))) continue;
                    if (dr > c1 or r1 + dc >= n_row or r1 + dr + dc >= n_row) continue;

                    const bottom_left_set = pos_bs.isSet(pos_hash(r1 + dc, c1 - dr));
                    const bottom_right_set = pos_bs.isSet(pos_hash(r1 + dr + dc, c1 - dr + dc));

                    if (bottom_left_set and bottom_right_set)
                        part_2 += 1;
                }
            }
        }
    }

    part_2 += part_1;

    std.debug.print("part 1: {d}\n", .{part_1});
    std.debug.print("part 2: {d}\n", .{part_2});
}
