const std = @import("std");

const Button = union(enum) {
    append: u64,
    multiply: u64,
    divide: u64,
    replace: struct {
        from: u4,
        to: u4,
    },
    oct,
    bksp,

    pub fn fromString(button: []const u8) !Button {
        if (std.mem.eql(u8, button, "bksp")) {
            return .bksp;
        }

        if (std.mem.eql(u8, button, "oct")) {
            return .oct;
        }

        if (std.mem.containsAtLeast(u8, button, 1, "->")) {
            var split_it = std.mem.splitSequence(u8, button, "->");
            const from = try std.fmt.parseInt(u4, split_it.next().?, 10);
            const to = try std.fmt.parseInt(u4, split_it.next().?, 10);

            return .{ .replace = .{ .from = from, .to = to } };
        }

        if (button[0] == '*') {
            return .{ .multiply = try std.fmt.parseInt(u64, button[1..], 10) };
        }

        if (button[0] == '/') {
            return .{ .divide = try std.fmt.parseInt(u64, button[1..], 10) };
        }

        return .{ .append = try std.fmt.parseInt(u64, button, 10) };
    }

    pub fn operate(self: Button, value: u64) u64 {
        return switch (self) {
            .append => |digit| value * 10 + digit,
            .multiply => |integer| value * integer,
            .divide => |integer| value / integer,
            .replace => |condition| {
                const from = condition.from;
                const to = condition.to;

                var ret_val: u64 = 0;
                var pow: u6 = 0;
                var value_copy = value;

                if (value_copy == 0 and from == 0) {
                    return to;
                }

                while (value_copy != 0) : (pow += 1) {
                    const digit = value_copy % 10;
                    ret_val += (if (digit == from) to else digit) * std.math.pow(u64, 10, pow);
                    value_copy /= 10;
                }

                return ret_val;
            },
            .bksp => value / 10,
            .oct => {
                var ret_val: u64 = 0;
                var pow: u6 = 0;
                var value_copy = value;

                while (value_copy != 0) : (pow += 1) {
                    const digit = value_copy % 8;
                    ret_val += digit * std.math.pow(u64, 10, pow);
                    value_copy /= 8;
                }

                return ret_val;
            },
        };
    }

    pub fn operateMany(buttons: []const Button, value: u64) u64 {
        var ret_val: u64 = value;

        for (buttons) |button| {
            const temp_ret_val = button.operate(ret_val);
            if (temp_ret_val <= 9999) ret_val = temp_ret_val;
        }

        return ret_val;
    }

    pub fn format(self: Button, writer: *std.Io.Writer) !void {
        switch (self) {
            .append => |digit| try writer.print("[{d}]", .{digit}),
            .multiply => |integer| try writer.print("[*{d}]", .{integer}),
            .divide => |integer| try writer.print("[/{d}]", .{integer}),
            .replace => |condition| {
                const from = condition.from;
                const to = condition.to;

                try writer.print("[{d}->{d}]", .{ from, to });
            },
            .bksp => try writer.print("[bksp]", .{}),
            .oct => try writer.print("[oct]", .{}),
        }
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var file = try cwd.openFile(io, "inputs/5.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    // var fixed_reader = std.Io.Reader.fixed("[9] [*9] [/2] [1->9] [oct] [bksp]");
    // const reader = &fixed_reader;

    var seen: std.AutoHashMap(u64, bool) = .init(allocator);
    defer seen.deinit();

    var buttons: std.ArrayList(Button) = .empty;
    defer buttons.deinit(allocator);

    while (try reader.takeDelimiter(']')) |raw_button| {
        if (std.mem.eql(u8, raw_button, "\n")) continue;

        const stripped_button = std.mem.trim(u8, raw_button, " [");
        try buttons.append(allocator, try Button.fromString(stripped_button));
    }

    std.debug.print("{any}\n", .{buttons.items});

    try seen.put(0, true);
    var part1: u64 = 0;
    var part2: u64 = 0;

    // for (0..buttons.items.len) |i| {
    //     const button1 = buttons.items[i];
    //     for (0..buttons.items.len) |j| {
    //         const button2 = buttons.items[j];
    //         for (0..buttons.items.len) |k| {
    //             const button3 = buttons.items[k];
    //
    //             const value = Button.operateMany(&[_]Button{ button1, button2, button3 }, 0);
    //
    //             if (!seen.contains(value)) {
    //                 part1 += value;
    //                 try seen.put(value, true);
    //             }
    //         }
    //
    //         const value = Button.operateMany(&[_]Button{ button1, button2 }, 0);
    //
    //         if (!seen.contains(value)) {
    //             part1 += value;
    //             try seen.put(value, true);
    //         }
    //     }
    //
    //     const value = Button.operateMany(&[_]Button{button1}, 0);
    //
    //     if (!seen.contains(value)) {
    //         part1 += value;
    //         try seen.put(value, true);
    //     }
    // }

    // seen.clearRetainingCapacity();

    // didnt work
    // inline for (1..10) |n| {
    //     std.debug.print("{d}\n", .{n});
    //     const Iterator = CombinationIterator(Button, n);
    //     var combi_it = Iterator.init(buttons.items);
    //
    //     while (combi_it.next()) |combi| {
    //         const value = Button.operateMany(&combi, 0);
    //
    //         if (!seen.contains(value)) {
    //             if (n <= 3) part1 += value;
    //             part2 += value;
    //             try seen.put(value, true);
    //             // std.debug.print("{any}\n", .{combi});
    //         }
    //     }
    // }

    var values: std.AutoHashMap(u64, bool) = .init(allocator);
    defer values.deinit();

    try values.put(0, true);

    var depth: usize = 1;
    while (true) : (depth += 1) {
        var next_values: std.AutoHashMap(u64, bool) = .init(allocator);
        defer next_values.deinit();

        var values_it = values.iterator();
        while (values_it.next()) |value| {
            for (0..buttons.items.len) |i| {
                const button = buttons.items[i];
                var result = button.operate(value.key_ptr.*);
                if (result > 9999) result = value.key_ptr.*;

                if (!next_values.contains(result))
                    try next_values.put(result, true);
            }
        }

        var done = true;

        var next_values_it = next_values.iterator();
        while (next_values_it.next()) |value| {
            if (!seen.contains(value.key_ptr.*)) {
                done = false;
                try seen.put(value.key_ptr.*, true);
                if (depth <= 3) part1 += value.key_ptr.*;
                part2 += value.key_ptr.*;
            }
        }

        values.deinit();
        values = next_values;
        next_values = .init(allocator);

        if (done) break;
    }

    std.debug.print("part 1: {d}\n", .{part1});
    std.debug.print("part 2: {d}\n", .{part2});
}

pub fn CombinationIterator(comptime T: type, comptime N: usize) type {
    return struct {
        const Self = @This();

        items: []const T,
        indices: [N]usize,
        done: bool = false,

        pub fn init(items: []const T) Self {
            std.debug.assert(N <= items.len);

            var result: Self = .{
                .items = items,
                .indices = undefined,
            };

            for (&result.indices) |*index| {
                index.* = 0;
            }

            return result;
        }

        pub fn next(self: *Self) ?[N]T {
            const arr_len = self.items.len;
            if (self.done) return null;

            var ret: [N]T = undefined;

            var prev_rolled_over = true;

            var idx: usize = N;
            while (idx > 0) {
                idx -= 1;
                ret[idx] = self.items[self.indices[idx]];

                if (prev_rolled_over) {
                    self.indices[idx] += 1;

                    if (self.indices[idx] == arr_len) {
                        self.indices[idx] = 0;
                        prev_rolled_over = true;
                    } else {
                        prev_rolled_over = false;
                    }
                }
            }

            self.done = prev_rolled_over;

            return ret;
        }
    };
}
