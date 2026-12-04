const std = @import("std");

// const Color = enum(u8) {
//     RED,
//     ORANGE,
//     YELLOW,
//     GREEN,
//     BLUE,
//     VIOLET,
//
//     pub fn fromU8(char: u8) !Color {
//         return switch (char) {
//             'r' => .RED,
//             'o' => .ORANGE,
//             'y' => .YELLOW,
//             'g' => .GREEN,
//             'b' => .BLUE,
//             'v' => .VIOLET,
//             else => error.InvalidColor,
//         };
//     }
// };

pub fn calc_barcode_instr(allocator: std.mem.Allocator, barcode: []u8) !u32 {
    const barcode_len = barcode.len;

    // start from length of 1
    for (1..barcode_len + 1) |n_instr| {
        var ok = true;

        // create a "bitset" for each idx in the sequence
        // var instr_seq = try allocator.alloc(std.EnumSet(Color), n_instr);
        // defer allocator.free(instr_seq);
        //
        // for (0..n_instr) |idx| {
        //     instr_seq[idx] = .empty;
        // }

        var instr_seq = try allocator.alloc(u6, n_instr);
        defer allocator.free(instr_seq);

        @memset(instr_seq, 0);

        // populate the set in the sequence from the barcode
        for (barcode, 0..) |char, idx| {
            if (char == '\n' or char == '?') continue;

            // instr_seq[idx % n_instr].insert(try Color.fromU8(char));

            const bit_idx: u3 = switch (char) {
                'r' => 0,
                'o' => 1,
                'y' => 2,
                'g' => 3,
                'b' => 4,
                'v' => 5,
                else => return error.InvalidColor,
            };

            instr_seq[idx % n_instr] |= (@as(u6, 1) << bit_idx);
        }

        // if all sets have at most 1 possibility then the sequence length is okay
        for (0..n_instr) |idx| {
            // if (instr_seq[idx].count() > 1) {
            if (@popCount(instr_seq[idx]) > 1) {
                ok = false;
            }
        }

        if (ok) {
            return @intCast(n_instr);
        }
    }

    return 0;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var file = try cwd.openFile(io, "inputs/4.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    var part1: u32 = 0;
    var part2: u32 = 0;

    var oneline_barcode: std.ArrayList(u8) = .empty;
    defer oneline_barcode.deinit(allocator);

    while (try reader.takeDelimiter('\n')) |barcode| {
        part1 += try calc_barcode_instr(allocator, barcode);

        try oneline_barcode.appendSlice(allocator, barcode);
    }

    std.debug.print("part 1: {d}\n", .{part1});

    part2 = try calc_barcode_instr(allocator, oneline_barcode.items);

    std.debug.print("part 2: {d}\n", .{part2});
}
