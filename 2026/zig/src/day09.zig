const std = @import("std");

const Direction = enum {
    UP,
    DOWN,
    LEFT,
    RIGHT,

    pub fn toVec(self: Direction) struct { dr: i32, dc: i32 } {
        return switch (self) {
            .UP => .{ .dr = -1, .dc = 0 },
            .DOWN => .{ .dr = 1, .dc = 0 },
            .LEFT => .{ .dr = 0, .dc = -1 },
            .RIGHT => .{ .dr = 0, .dc = 1 },
        };
    }
};

const Connection = struct {
    r: usize,
    c: usize,
    dirs: std.EnumSet(Direction),

    pub fn format(self: Connection, writer: *std.Io.Writer) !void {
        try writer.print("({d},{d}) ", .{ self.r, self.c });
        try writer.print("{d} dirs ", .{self.dirs.count()});
        var dirs_it = self.dirs.iterator();
        while (dirs_it.next()) |dir| {
            try writer.print("{any} ", .{dir});
        }
    }
};

pub fn ascConnection(_: void, a: Connection, b: Connection) std.math.Order {
    return std.math.order(a.dirs.count(), b.dirs.count());
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    const storage = arena.allocator();

    var file = try cwd.openFile(io, "inputs/9.txt", .{});
    defer file.close(io);

    // var buffer: [1024]u8 = undefined;
    // var file_reader = file.reader(io, &buffer);
    // const reader = &file_reader.interface;

    var fixed_reader = std.Io.Reader.fixed(
        \\...#..
        \\......
        \\F...F.
        \\L..7..
        \\......
        \\...#..
    );
    const reader = &fixed_reader;

    var grid_dyn: std.ArrayList([]u8) = .empty;
    defer grid_dyn.deinit(storage);

    while (try reader.takeDelimiter('\n')) |line| {
        try grid_dyn.append(allocator, try storage.dupe(u8, line));
    }

    const grid = grid_dyn.items;

    const n_row = grid.len;
    const n_col = grid[0].len;

    std.debug.print("{d} {d}\n", .{ n_row, n_col });

    var connections: std.PriorityQueue(Connection, void, ascConnection) = .empty;
    defer connections.deinit(storage);

    const all_dirs: std.EnumSet(Direction) = .full;

    for (0..n_row) |r| {
        for (0..n_col) |c| {
            const char = grid[r][c];
            if (char == '.') {
                try connections.push(storage, getNewConnection(&grid, r, c, all_dirs));
            }
        }
    }

    while (true) {
        var new_connections: std.PriorityQueue(Connection, void, ascConnection) = .empty;
        var updated_something = false;
        while (connections.count() != 0) {
            const conn = connections.pop().?;
            if (conn.dirs.count() == 2) {
                updated_something = true;
                grid[conn.r][conn.c] = dirsToChar(&conn.dirs);
                continue;
            }

            try new_connections.push(storage, getNewConnection(&grid, conn.r, conn.c, conn.dirs));
        }

        connections.deinit(storage);
        connections = new_connections;

        if (!updated_something) break;
    }

    printGrid(&grid);

    std.debug.print("part 1: {d}\n", .{calcPrintCost(&grid)});
}

pub fn getNewConnection(grid: *const [][]u8, r: usize, c: usize, dirs: std.EnumSet(Direction)) Connection {
    var dir_it = dirs.iterator();
    var new_dirs_optional: std.EnumSet(Direction) = .empty;
    var new_dirs_forced: std.EnumSet(Direction) = .empty;

    while (dir_it.next()) |dir| {
        const dir_vec = dir.toVec();
        const nr: i32 = @as(i32, @intCast(r)) + dir_vec.dr;
        const nc: i32 = @as(i32, @intCast(c)) + dir_vec.dc;

        if (nr >= 0 and nr < grid.len and nc >= 0 and nc < grid.*[0].len) {
            switch (grid.*[@intCast(nr)][@intCast(nc)]) {
                '#' => continue,
                '.' => new_dirs_optional.insert(dir),
                '|' => if (dir == .UP or dir == .DOWN) new_dirs_forced.insert(dir),
                '-' => if (dir == .LEFT or dir == .RIGHT) new_dirs_forced.insert(dir),
                'F' => if (dir == .LEFT or dir == .UP) new_dirs_forced.insert(dir),
                '7' => if (dir == .RIGHT or dir == .UP) new_dirs_forced.insert(dir),
                'L' => if (dir == .LEFT or dir == .DOWN) new_dirs_forced.insert(dir),
                'J' => if (dir == .RIGHT or dir == .DOWN) new_dirs_forced.insert(dir),
                else => unreachable,
            }
        }
    }

    if (new_dirs_forced.count() == 2) {
        return .{ .r = r, .c = c, .dirs = new_dirs_forced };
    } else {
        return .{ .r = r, .c = c, .dirs = new_dirs_forced.unionWith(new_dirs_optional) };
    }
}

pub fn charCost(char: u8) u64 {
    return switch (char) {
        '|' => 2,
        '-' => 3,
        'F' => 5,
        '7' => 7,
        'L' => 11,
        'J' => 13,
        else => 0,
    };
}

pub fn calcPrintCost(grid: *const [][]u8) u64 {
    var cost: u64 = 0;
    for (grid.*, 0..) |row, r| {
        for (row, 0..) |char, c| {
            cost += charCost(char) * (1 + r + c * 1000);
        }
    }

    return cost;
}

pub fn printGrid(grid: *const [][]u8) void {
    for (grid.*) |row| {
        for (row) |char| {
            std.debug.print("{c}", .{char});
        }
        std.debug.print("\n", .{});
    }
}

pub fn dirsToChar(dirs: *const std.EnumSet(Direction)) u8 {
    if (dirs.count() != 2) return '.';
    if (dirs.contains(.DOWN)) {
        if (dirs.contains(.UP)) return '|';
        if (dirs.contains(.RIGHT)) return 'F';
        if (dirs.contains(.LEFT)) return '7';
    } else if (dirs.contains(.LEFT)) {
        if (dirs.contains(.UP)) return 'J';
        if (dirs.contains(.RIGHT)) return '-';
    }
    return 'L';
}
