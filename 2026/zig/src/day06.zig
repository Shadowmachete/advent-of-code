const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var file = try cwd.openFile(io, "inputs/6.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    // var fixed_reader = std.Io.Reader.fixed(
    //     \\7-8
    //     \\6-9,8
    //     \\1-4,6
    //     \\5-7,6,2
    //     \\9-2,4
    //     \\3-1
    //     \\8-3
    // );
    // const reader = &fixed_reader;

    var mappings: std.AutoHashMap(u16, std.AutoHashMap(u16, void)) = .init(allocator);

    while (try reader.takeDelimiter('\n')) |line| {
        var split_it = std.mem.splitAny(u8, line, "-,");

        const n1 = try std.fmt.parseInt(u16, split_it.next().?, 10);
        const gop_n1 = try mappings.getOrPut(n1);
        if (!gop_n1.found_existing) {
            gop_n1.value_ptr.* = .init(allocator);
        }

        while (split_it.next()) |n2_str| {
            const n2 = try std.fmt.parseInt(u16, n2_str, 10);
            const gop_n2 = try mappings.getOrPut(n2);
            if (!gop_n2.found_existing) {
                gop_n2.value_ptr.* = .init(allocator);
            }

            try mappings.getPtr(n1).?.put(n2, {});
            try mappings.getPtr(n2).?.put(n1, {});
        }
    }

    const n_cols = std.math.sqrt(mappings.count());
    const center_idx = n_cols / 2;

    // find any corner
    var mappings_it = mappings.iterator();
    var current: struct { key: u16, maps_to: *std.AutoHashMap(u16, void) } = undefined;

    while (mappings_it.next()) |mapping| {
        // const key = mapping.key_ptr.*;
        //
        // var key_mapping_it = mapping.value_ptr.*.iterator();
        //
        // std.debug.print("{d} ->", .{key});
        //
        // while (key_mapping_it.next()) |key_mapping| {
        //     std.debug.print(" {d}", .{key_mapping.key_ptr.*});
        // }
        // std.debug.print("\n", .{});

        if (mapping.value_ptr.count() == 2) {
            current = .{ .key = mapping.key_ptr.*, .maps_to = mapping.value_ptr };
            break;
        }
    }

    var seen: std.AutoHashMap(u16, void) = .init(allocator);

    for (0..center_idx) |_| {
        try seen.put(current.key, {});

        const current_mappings = current.maps_to;

        var current_mappings_it = current_mappings.iterator();

        var n1: u16 = 0;
        var n2: u16 = 0;

        while (current_mappings_it.next()) |mapping| {
            if (!seen.contains(mapping.key_ptr.*)) {
                if (n1 == 0) {
                    n1 = mapping.key_ptr.*;
                } else {
                    n2 = mapping.key_ptr.*;
                }
            }
        }

        const n1_mappings = mappings.getPtr(n1).?;
        const n2_mappings = mappings.getPtr(n2).?;

        var n1_mappings_it = n1_mappings.iterator();

        while (n1_mappings_it.next()) |n1_mapping| {
            if (n2_mappings.contains(n1_mapping.key_ptr.*) and !seen.contains(n1_mapping.key_ptr.*)) {
                current = .{ .key = n1_mapping.key_ptr.*, .maps_to = mappings.getPtr(n1_mapping.key_ptr.*).? };
                break;
            }
        }

        try seen.put(n1, {});
        try seen.put(n2, {});
    }

    std.debug.print("part 1: {d}\n", .{current.key});

    // TODO: i am very confused by part 2
    // seems it can be done graphically but i dont really care so much about that aspect of solving the problem so i shall leave it here

    // var values: std.Deque(struct { id: u16, coords: struct { row: u16, col: u16 } }) = try .initCapacity(allocator, 3);
    // defer values.deinit(allocator);
    //
    // try values.pushBack(allocator, .{
    //     .id = 1,
    //     .coords = .{ 47, 30 },
    // });
    //
    // try values.pushBack(allocator, .{
    //     .id = 2,
    //     .coords = .{ 29, 59 },
    // });
    //
    // try values.pushBack(allocator, .{
    //     .id = 3,
    //     .coords = .{ 56, 35 },
    // });
    //
    // while (values.len > 0) {
    //     const item = values.popFront().?;
    //     const id = item.id;
    //     const coords = item.coords;
    //
    //     const maps = mappings.getPtr(id).?;
    // }
}
