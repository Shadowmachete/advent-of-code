const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var file = try cwd.openFile(io, "inputs/1.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    var counter: std.array_hash_map.Auto(u16, u16) = .empty;
    defer counter.deinit(allocator);

    while (try reader.takeDelimiter('\n')) |line| {
        const integer = try std.fmt.parseInt(u16, line, 10);

        const gop = try counter.getOrPut(allocator, integer);
        if (gop.found_existing) {
            gop.value_ptr.* += 1;
        } else {
            gop.value_ptr.* = 1;
        }
    }

    const ByCount = struct {
        values: []const u16,
        asc: bool,

        pub fn lessThan(ctx: @This(), a: usize, b: usize) bool {
            if (ctx.asc) {
                return ctx.values[a] > ctx.values[b];
            } else {
                return ctx.values[a] < ctx.values[b];
            }
        }
    };

    counter.sort(ByCount{ .values = counter.values(), .asc = true });

    var counter_it = counter.iterator();
    const common_1: u64 = counter_it.next().?.key_ptr.*;
    const common_2: u64 = counter_it.next().?.key_ptr.*;
    const common_3: u64 = counter_it.next().?.key_ptr.*;

    std.debug.print("part 1: {d}\n", .{common_1 * common_2 * common_3});

    counter.sort(ByCount{ .values = counter.values(), .asc = false });

    counter_it = counter.iterator();

    const rare_1: u64 = counter_it.next().?.key_ptr.*;
    const rare_2: u64 = counter_it.next().?.key_ptr.*;
    const rare_3: u64 = counter_it.next().?.key_ptr.*;

    std.debug.print("part 2: {d}\n", .{rare_1 * rare_2 * rare_3});
}
