const std = @import("std");

const Vec2 = struct {
    x: f64,
    y: f64,

    pub fn fromString(xy: []const u8) !Vec2 {
        var split_it = std.mem.splitScalar(u8, xy, ',');

        const x: f64 = @floatFromInt(try std.fmt.parseInt(i64, split_it.next().?, 10));
        const y: f64 = @floatFromInt(try std.fmt.parseInt(i64, split_it.next().?, 10));

        return .{ .x = x, .y = y };
    }

    pub fn format(self: Vec2, writer: *std.Io.Writer) !void {
        try writer.print("({d},{d})", .{ self.x, self.y });
    }
};

const VarCoeffPair = struct {
    id: usize,
    coeff: f64,
};

const Equation = struct {
    entries: std.ArrayList(VarCoeffPair) = .empty,
    constant: f64,

    pub fn fromSlice(allocator: std.mem.Allocator, ids: []const usize, coeffs: []const f64, constant: f64) !Equation {
        if (ids.len != coeffs.len) return error.IdCoeffLengthMismatch;

        var entries: std.ArrayList(VarCoeffPair) = .empty;

        for (ids, coeffs) |id, coeff| {
            try entries.append(allocator, .{ .id = id, .coeff = coeff });
        }

        return .{
            .entries = entries,
            .constant = constant,
        };
    }

    pub fn hasVar(self: Equation, var_id: usize) bool {
        // TODO: can replace with binary search
        for (self.entries.items) |pair| {
            if (pair.id == var_id) {
                return pair.coeff != 0;
            }
        }
        return false;
    }

    pub fn getVarIdx(self: Equation, var_id: usize) !usize {
        // TODO: can replace with binary search
        for (self.entries.items, 0..) |pair, idx| {
            if (pair.id == var_id) {
                return idx;
            }
        }

        return error.VarNotInEquation;
    }

    pub fn getVarCoeffFromId(self: Equation, var_id: usize) f64 {
        // TODO: can replace with binary search
        for (self.entries.items) |pair| {
            if (pair.id == var_id) {
                return pair.coeff;
            }
        }

        return 0;
    }

    pub fn getVarCoeffFromIdx(self: Equation, var_idx: usize) f64 {
        if (var_idx > self.entries.items.len) return 0;

        return self.entries.items[var_idx].coeff;
    }

    pub fn append(self: *Equation, allocator: std.mem.Allocator, id: usize, coeff: f64) !void {
        try self.entries.append(allocator, .{ .id = id, .coeff = coeff });
    }

    pub fn scale(self: *Equation, factor: f64) void {
        for (self.entries.items) |*pair| {
            pair.coeff *= factor;
        }

        self.constant *= factor;
    }

    pub fn sub(self: *Equation, allocator: std.mem.Allocator, other: *const Equation) !void {
        var new_entries: std.ArrayList(VarCoeffPair) = try self.entries.clone(allocator);
        errdefer new_entries.deinit(allocator);

        outer: for (other.entries.items) |other_pair| {
            // TODO: replace with binary search
            for (self.entries.items) |*pair| {
                if (pair.id == other_pair.id) {
                    pair.coeff -= other_pair.coeff;
                    continue :outer;
                }
            }

            try new_entries.append(allocator, .{ .id = other_pair.id, .coeff = -other_pair.coeff });
        }

        // TODO: sort new_entries for binary search
        self.entries.deinit(allocator);
        self.entries = new_entries;
        self.constant -= other.constant;
    }

    pub fn subScaled(self: *Equation, allocator: std.mem.Allocator, other: *const Equation, factor: f64) !void {
        var new_entries: std.ArrayList(VarCoeffPair) = try self.entries.clone(allocator);
        errdefer new_entries.deinit(allocator);

        outer: for (other.entries.items) |other_pair| {
            // TODO: replace with binary search
            for (self.entries.items, 0..) |pair, idx| {
                if (pair.id == other_pair.id) {
                    new_entries.items[idx].coeff -= other_pair.coeff * factor;
                    continue :outer;
                }
            }

            try new_entries.append(allocator, .{ .id = other_pair.id, .coeff = -other_pair.coeff * factor });
        }

        // TODO: sort new_entries for binary search
        self.entries.deinit(allocator);
        self.entries = new_entries;
        self.constant -= other.constant * factor;
    }

    pub fn deinit(self: *Equation, allocator: std.mem.Allocator) void {
        self.entries.deinit(allocator);
    }

    pub fn format(self: Equation, writer: *std.Io.Writer) !void {
        for (self.entries.items) |pair| {
            if (pair.coeff == 0) continue;
            try writer.print("{d}*${d} ", .{ pair.coeff, pair.id });
        }
        try writer.print("= {d}", .{self.constant});
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const allocator = std.heap.page_allocator;

    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    const storage = arena.allocator();

    var file = try cwd.openFile(io, "inputs/7.txt", .{});
    defer file.close(io);

    var buffer: [1024]u8 = undefined;
    var file_reader = file.reader(io, &buffer);
    const reader = &file_reader.interface;

    var variable_names: std.ArrayList([]const u8) = .empty;
    defer variable_names.deinit(storage);

    var column_by_name: std.StringHashMap(usize) = .init(storage);
    defer column_by_name.deinit();

    var equations: std.ArrayList(Equation) = try .initCapacity(storage, 256);
    defer equations.deinit(storage);
    defer {
        for (equations.items) |*eqn| {
            eqn.deinit(storage);
        }
    }

    while (try reader.takeDelimiter('\n')) |instruction| {
        const stable_instr = try storage.dupe(u8, instruction);
        try parseAndAppendInstruction(storage, &variable_names, &column_by_name, &equations, stable_instr);
    }

    const SHOVEL_x_id = column_by_name.get("SHOVEL_x").?;
    const SHOVEL_y_id = column_by_name.get("SHOVEL_y").?;
    const X_x_id = column_by_name.get("X_x").?;
    const X_y_id = column_by_name.get("X_y").?;

    try rref(storage, &equations, variable_names.items.len);

    var SHOVEL_x_coord: f64 = 0;
    var SHOVEL_y_coord: f64 = 0;
    var X_x_coord: f64 = 0;
    var X_y_coord: f64 = 0;

    for (equations.items) |equation| {
        if (SHOVEL_x_coord == 0 and equation.hasVar(SHOVEL_x_id)) {
            SHOVEL_x_coord = equation.constant;
        } else if (SHOVEL_y_coord == 0 and equation.hasVar(SHOVEL_y_id)) {
            SHOVEL_y_coord = equation.constant;
        } else if (X_x_coord == 0 and equation.hasVar(X_x_id)) {
            X_x_coord = equation.constant;
        } else if (X_y_coord == 0 and equation.hasVar(X_y_id)) {
            X_y_coord = equation.constant;
        }
    }

    std.debug.print("part 1: {d},{d}\n", .{ SHOVEL_x_coord, SHOVEL_y_coord });
    std.debug.print("part 2: {d},{d}\n", .{ X_x_coord, X_y_coord });
}

pub fn rref(allocator: std.mem.Allocator, equations: *std.ArrayList(Equation), n_var: usize) !void {
    var pivot_row: usize = 0;
    const n_row = equations.items.len;
    for (0..n_var) |var_id| {
        if (pivot_row == n_row) break;

        // find candidate row to swap into position
        var cand_row: usize = std.math.maxInt(usize);
        for (pivot_row..n_row) |r| {
            if (equations.items[r].hasVar(var_id)) {
                cand_row = r;
                break;
            }
        }

        if (cand_row == std.math.maxInt(usize)) continue;

        const temp = equations.items[cand_row];
        equations.items[cand_row] = equations.items[pivot_row];
        equations.items[pivot_row] = temp;

        const pivot_var_idx = try equations.items[pivot_row].getVarIdx(var_id);
        equations.items[pivot_row].scale(1.0 / equations.items[pivot_row].getVarCoeffFromIdx(pivot_var_idx));

        // std.debug.print("var_id {d} pivot_row {d} cand_row {d} pivot_eqn {f}\n", .{ var_id, pivot_row, cand_row, equations.items[pivot_row] });

        for (pivot_row + 1..n_row) |r| {
            const factor = equations.items[r].getVarCoeffFromId(var_id);
            if (factor == 0) continue;

            // std.debug.print("row {d} has var coeff {d}\n", .{ r, factor });
            // std.debug.print("row {d} before {f}\n", .{ r, equations.items[r] });

            try equations.items[r].subScaled(allocator, &equations.items[pivot_row], factor);

            // std.debug.print("row {d} after {f}\n", .{ r, equations.items[r] });
        }

        pivot_row += 1;
    }

    pivot_row -= 1;

    while (pivot_row > 0) : (pivot_row -= 1) {
        var var_id: usize = std.math.maxInt(usize);
        for (equations.items[pivot_row].entries.items) |pair| {
            if (pair.id < var_id and pair.coeff != 0) var_id = pair.id;
        }

        var r = pivot_row - 1;
        while (r > 0) : (r -= 1) {
            const factor = equations.items[r].getVarCoeffFromId(var_id);
            if (factor == 0) continue;

            try equations.items[r].subScaled(allocator, &equations.items[pivot_row], factor);
        }
    }
}

pub fn getOrAddColumn(
    allocator: std.mem.Allocator,
    names: *std.ArrayList([]const u8),
    column_by_name: *std.StringHashMap(usize),
    name: []const u8,
) !usize {
    if (column_by_name.get(name)) |index| return index;

    const index = names.items.len;
    try names.append(allocator, name);
    try column_by_name.put(name, index);
    return index;
}

pub fn parseAndAppendInstruction(
    allocator: std.mem.Allocator,
    variable_names: *std.ArrayList([]const u8),
    column_by_name: *std.StringHashMap(usize),
    equations: *std.ArrayList(Equation),
    instr: []const u8,
) !void {
    var split_it = std.mem.splitScalar(u8, instr, ' ');
    const v1 = split_it.next().?;
    const v1_x = try std.mem.concat(allocator, u8, &.{ v1, "_x" });
    const v1_y = try std.mem.concat(allocator, u8, &.{ v1, "_y" });

    const v1_x_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v1_x);
    const v1_y_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v1_y);

    _ = split_it.next();
    const next = split_it.next().?;
    if (std.mem.eql(u8, next, "between")) {
        const v2 = split_it.next().?;
        const v2_x = try std.mem.concat(allocator, u8, &.{ v2, "_x" });
        const v2_y = try std.mem.concat(allocator, u8, &.{ v2, "_y" });

        const v2_x_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v2_x);
        const v2_y_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v2_y);

        _ = split_it.next();
        const v3 = split_it.next().?;
        const v3_x = try std.mem.concat(allocator, u8, &.{ v3, "_x" });
        const v3_y = try std.mem.concat(allocator, u8, &.{ v3, "_y" });

        const v3_x_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v3_x);
        const v3_y_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v3_y);

        try equations.append(allocator, try Equation.fromSlice(allocator, &.{ v1_x_idx, v2_x_idx, v3_x_idx }, &.{ 2.0, -1.0, -1.0 }, 0.0));
        try equations.append(allocator, try Equation.fromSlice(allocator, &.{ v1_y_idx, v2_y_idx, v3_y_idx }, &.{ 2.0, -1.0, -1.0 }, 0.0));

        return;
    }

    if (std.mem.eql(u8, next, "at")) {
        const abs = try Vec2.fromString(split_it.next().?);

        try equations.append(allocator, try Equation.fromSlice(allocator, &.{v1_x_idx}, &.{1.0}, abs.x));
        try equations.append(allocator, try Equation.fromSlice(allocator, &.{v1_y_idx}, &.{1.0}, abs.y));

        return;
    }

    const offs = try Vec2.fromString(next);
    _ = split_it.next();
    const v2 = split_it.next().?;
    const v2_x = try std.mem.concat(allocator, u8, &.{ v2, "_x" });
    const v2_y = try std.mem.concat(allocator, u8, &.{ v2, "_y" });

    const v2_x_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v2_x);
    const v2_y_idx = try getOrAddColumn(allocator, variable_names, column_by_name, v2_y);

    try equations.append(allocator, try Equation.fromSlice(allocator, &.{ v1_x_idx, v2_x_idx }, &.{ 1.0, -1.0 }, offs.x));
    try equations.append(allocator, try Equation.fromSlice(allocator, &.{ v1_y_idx, v2_y_idx }, &.{ 1.0, -1.0 }, offs.y));
}
