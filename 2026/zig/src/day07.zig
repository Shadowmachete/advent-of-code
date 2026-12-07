const std = @import("std");

const Coordinate = struct {
    x: i32,
    y: i32,

    pub fn fromString(coordinate: []const u8) !Coordinate {
        var split_it = std.mem.splitScalar(u8, coordinate, ',');

        const x = try std.fmt.parseInt(i32, split_it.next().?, 10);
        const y = try std.fmt.parseInt(i32, split_it.next().?, 10);

        return .{ .x = x, .y = y };
    }

    pub fn format(self: Coordinate, writer: *std.Io.Writer) !void {
        try writer.print("({d},{d})", .{ self.x, self.y });
    }

    pub fn add(self: Coordinate, vec: Vec2) Coordinate {
        return .{
            .x = self.x + vec.x,
            .y = self.y + vec.y,
        };
    }
};

const Vec2 = struct {
    x: i32,
    y: i32,

    pub fn fromString(xy: []const u8) !Vec2 {
        var split_it = std.mem.splitScalar(u8, xy, ',');

        const x = try std.fmt.parseInt(i32, split_it.next().?, 10);
        const y = try std.fmt.parseInt(i32, split_it.next().?, 10);

        return .{ .x = x, .y = y };
    }

    pub fn format(self: Vec2, writer: *std.Io.Writer) !void {
        try writer.print("({d}, {d})", .{ self.x, self.y });
    }
};

const Instruction = struct {
    label: []const u8,
    operation: union(enum) { absolute: Coordinate, offset: struct {
        offs: Vec2,
        label: []const u8,
    }, between: struct {
        label1: []const u8,
        label2: []const u8,
    } },

    pub fn fromString(instruction: []const u8) !Instruction {
        var split_it = std.mem.splitScalar(u8, instruction, ' ');

        const label = split_it.next().?;
        _ = split_it.next();
        const next = split_it.next().?;
        if (std.mem.eql(u8, next, "between")) {
            const label1 = split_it.next().?;
            _ = split_it.next();
            const label2 = split_it.next().?;

            return .{ .label = label, .operation = .{ .between = .{
                .label1 = label1,
                .label2 = label2,
            } } };
        }

        if (std.mem.eql(u8, next, "at")) {
            const coord = split_it.next().?;

            return .{ .label = label, .operation = .{ .absolute = try Coordinate.fromString(coord) } };
        }

        const offs = try Vec2.fromString(next);
        _ = split_it.next();
        const offs_label = split_it.next().?;

        return .{ .label = label, .operation = .{ .offset = .{ .offs = offs, .label = offs_label } } };
    }

    pub fn format(self: Instruction, writer: *std.Io.Writer) !void {
        try writer.print("{s}: ", .{self.label});
        switch (self.operation) {
            .absolute => |coordinate| try writer.print("{f}", .{coordinate}),
            .offset => |offset| try writer.print("{s} + {f}", .{ offset.label, offset.offs }),
            .between => |between| try writer.print("between {s} + {s}", .{ between.label1, between.label2 }),
        }
    }

    pub fn calculate(self: Instruction, instructions: *std.StringHashMap(Instruction)) !Coordinate {
        switch (self.operation) {
            .absolute => |coordinate| return coordinate,
            .offset => |offset| {
                const offs_label_instr = instructions.get(offset.label).?;
                return (try calculate(offs_label_instr, instructions)).add(offset.offs);
            },
            .between => |between| {
                const label1_instr = instructions.get(between.label1).?;
                const label2_instr = instructions.get(between.label2).?;

                const label1_coord = try calculate(label1_instr, instructions);
                const label2_coord = try calculate(label2_instr, instructions);

                return .{
                    .x = @divExact(label1_coord.x + label2_coord.x, 2),
                    .y = @divExact(label1_coord.y + label2_coord.y, 2),
                };
            },
        }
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

    var instructions: std.StringHashMap(Instruction) = .init(allocator);
    defer instructions.deinit();

    while (try reader.takeDelimiter('\n')) |line| {
        const stable_line = try storage.dupe(u8, line);
        const instr = try Instruction.fromString(stable_line);

        // std.debug.print("{f}\n", .{instr});
        try instructions.put(instr.label, instr);
    }

    const shovel_instruction = instructions.get("SHOVEL").?;
    const shovel_coord = try shovel_instruction.calculate(&instructions);
    std.debug.print("part 1: {f}\n", .{shovel_coord});

    // TODO: there is so much to track
    // they can be assigned to multiple times so if i dont do this manually i need to figure out how to track those things and detect which are identical tags

    // X is between JSVPTW and SSWTFD
    // RQV is between JSVPTW and SSWTFD
    // X = RQV
    // RQV is -21,-4 from WS
    // BT is -21,-4 from WS
    // RQV = BT
    // BT is between FH and GRBJMN
    // QD is between FH and GRBJMN
    // BT = QD
    // QMRH is +181,-27 from QD
    // QMRH is +181,-27 from DQMH
    // DQMH = QD
    // DQMH is -188,+16 from BR
    // CTSSJ is between BR and PQFDS
    // CTSSJ is between MFRW and TJRP
    //
    // GFKJ is -38,+270 from MFRW
    // GFKJ is between DQH and S
    //
    // S is between KBJRCM and BDG
    // BQWS is +308,-47 from KBJRCM
    // SKQ is between BQWS and NWSRT
    // BDG is -308,+47 from NWSRT
    //
    // S = SKQ + (+308,-47)
    //
    // SKQ is between TKPQ and NCPN
    // CBV is +45,-251 from TKPQ
    // NCPN is between DCBD and BKHSR
    //
    // NP is between DQH and QNPG
    //
    // TJRP is -254,+39 from VHNR
    // PQFDS is -12,-96 from DRGTPN
    const x_instruction = instructions.get("WS").?;
    const x_coord = try x_instruction.calculate(&instructions);

    std.debug.print("part 2: {f}\n", .{x_coord});
}
