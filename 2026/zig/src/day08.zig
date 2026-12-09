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

    // var password: std.ArrayList(u8) = .empty;
    // defer password.deinit(alloc);
    //
    // try password.appendSlice(alloc, seed);
    //
    // var step: u64 = 1;
    //
    // while (password.items.len < password_start + password_len) : (step += 1) {
    //     const clone_to_copy = try alloc.dupe(u8, password.items[step - 1 .. 2 * step - 1]);
    //     std.mem.reverse(u8, clone_to_copy);
    //     try password.appendSlice(alloc, clone_to_copy);
    // }
    //
    // std.debug.print("part 1: {s}\n", .{password.items[password_start - 1 .. password_start + password_len - 1]});

    var cache: std.AutoHashMap(u64, u8) = .init(alloc);
    defer cache.deinit();

    std.debug.print("part 1: ", .{});
    for (password_start - 1..password_start + password_len - 1) |N| {
        std.debug.print("{c}", .{try getNthCharacter(seed, N, &cache)});
    }
    std.debug.print("\n", .{});

    std.debug.print("part 2: ", .{});
    for (password_start + 100000000000000 - 1..password_start + 100000000000000 + password_len - 1) |N| {
        std.debug.print("{c}", .{try getNthCharacter(seed, N, &cache)});
    }
    std.debug.print("\n", .{});
}

pub fn getNthCharacter(seed: []const u8, N: u64, cache: *std.AutoHashMap(u64, u8)) !u8 {
    if (N < seed.len) return seed[N];

    if (cache.contains(N)) return cache.get(N).?;

    // Nth step adds N characters
    // so 1->(N-1)th step add N(N-1)/2 characters
    // After Nth step there are N(N+1)/2 + seed.len characters
    //
    // (M^2 - M) / 2 + seed.len < N
    // M^2 - M < 2(N - seed.len)
    // (M - 1/2)^2 < 2(N - seed.len) + 1/4
    // M < 1/2 + sqrt(2*N - 2*seed.len + 1/4)
    //
    // So for Nth character, its is added on step M

    const step_added: u64 = @floor(0.5 + std.math.sqrt(2 * @as(f32, @floatFromInt(N)) - 2 * @as(f32, @floatFromInt(seed.len)) + 0.25));
    const position_within_step = (step_added + 1) * step_added / 2 + seed.len - N - 1;

    const char = try getNthCharacter(seed, step_added - 1 + position_within_step, cache);
    try cache.put(N, char);
    return char;
}
