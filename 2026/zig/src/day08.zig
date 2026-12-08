const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    var file = try cwd.openFile(io, "inputs/8.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    // var fixed_reader = std.Io.Reader.fixed(
    //     \\Seed: abcde
    //     \\Password start: 60
    //     \\Password length: 8
    // );
    // const reader = &fixed_reader;

    var line = (try reader.takeDelimiter('\n')).?;

    var split_it = std.mem.splitSequence(u8, line, ": ");
    _ = split_it.next();
    const seed = try alloc.dupe(u8, split_it.next().?);

    line = (try reader.takeDelimiter('\n')).?;

    split_it = std.mem.splitSequence(u8, line, ": ");
    _ = split_it.next();
    const password_start = try std.fmt.parseInt(u64, split_it.next().?, 10);

    line = (try reader.takeDelimiter('\n')).?;

    split_it = std.mem.splitSequence(u8, line, ": ");
    _ = split_it.next();
    const password_len = try std.fmt.parseInt(u64, split_it.next().?, 10);

    var password: std.ArrayList(u8) = .empty;
    defer password.deinit(alloc);

    try password.appendSlice(alloc, seed);

    var step: u64 = 1;

    while (password.items.len < password_start + password_len) : (step += 1) {
        const clone_to_copy = try alloc.dupe(u8, password.items[step - 1 .. 2 * step - 1]);
        std.mem.reverse(u8, clone_to_copy);
        try password.appendSlice(alloc, clone_to_copy);
    }

    std.debug.print("part 1: {s}\n", .{password.items[password_start - 1 .. password_start + password_len - 1]});

    // obviously need to use some sort of dynamic technique instead of storing the whole string
    // first optimisation i can think of is dropping the characters at the front that have already been parsed
    // since each step adds step number of characters, to get the length of around 100000000000000, would need step(step + 1) / 2 > 100000000000000
    // which is step > 10^7
}
