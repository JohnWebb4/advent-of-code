const std = @import("std");

pub fn productOfThreeMostCommonIds(gpa: std.mem.Allocator, ids: []const i32) !i32 {
    var id_map: std.AutoHashMap(i32, usize) = .init(gpa);
    defer id_map.deinit();

    for (ids) |id| {
        const current_count = id_map.get(id) orelse 0;

        try id_map.put(id, current_count + 1);
    }

    var count_priority_queue: std.PriorityQueue(struct { i32, usize }, void, descIds) = .empty;
    defer count_priority_queue.deinit(gpa);

    var id_map_iter = id_map.iterator();
    while (id_map_iter.next()) |entry| {
        try count_priority_queue.push(gpa, .{ entry.key_ptr.*, entry.value_ptr.* });
    }

    return count_priority_queue.pop().?[0] * count_priority_queue.pop().?[0] * count_priority_queue.pop().?[0];
}

pub fn productOfThreeLeastCommonIds(gpa: std.mem.Allocator, ids: []const i32) !i32 {
    var id_map: std.AutoHashMap(i32, usize) = .init(gpa);
    defer id_map.deinit();

    for (ids) |id| {
        const current_count = id_map.get(id) orelse 0;

        try id_map.put(id, current_count + 1);
    }

    var count_priority_queue: std.PriorityQueue(struct { i32, usize }, void, ascIds) = .empty;
    defer count_priority_queue.deinit(gpa);

    var id_map_iter = id_map.iterator();
    while (id_map_iter.next()) |entry| {
        try count_priority_queue.push(gpa, .{ entry.key_ptr.*, entry.value_ptr.* });
    }

    return count_priority_queue.pop().?[0] * count_priority_queue.pop().?[0] * count_priority_queue.pop().?[0];
}

fn ascIds(_: void, a: struct { i32, usize }, b: struct { i32, usize }) std.math.Order {
    return std.math.order(a[1], b[1]);
}

fn descIds(_: void, a: struct { i32, usize }, b: struct { i32, usize }) std.math.Order {
    return std.math.order(b[1], a[1]);
}

fn parseFile(io: std.Io, gpa: std.mem.Allocator, filename: []const u8) ![]i32 {
    const contents = try std.Io.Dir.cwd().readFileAlloc(io, filename, gpa, .unlimited);
    defer gpa.free(contents);

    var list: std.ArrayList(i32) = .empty;
    errdefer list.deinit(gpa);

    var it = std.mem.tokenizeAny(u8, contents, "\r\n");
    while (it.next()) |line| {
        const value = try std.fmt.parseInt(i32, line, 10);
        try list.append(gpa, value);
    }

    return list.toOwnedSlice(gpa);
}

test "part one test" {
    const ids = [_]i32{
        57,
        57,
        55,
        57,
        76,
        78,
        57,
        45,
        43,
        78,
        43,
        76,
        43,
        78,
        57,
        45,
        57,
        76,
        43,
        43,
        76,
    };

    const gpa = std.testing.allocator;

    try std.testing.expectEqual(186276, productOfThreeMostCommonIds(gpa, &ids));
}

test "part one input" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const ids = try parseFile(io, gpa, "./input.txt");
    defer gpa.free(ids);

    try std.testing.expectEqual(239018234, productOfThreeMostCommonIds(gpa, ids));
}

test "part two test one" {
    const ids = [_]i32{
        57,
        57,
        55,
        57,
        76,
        78,
        57,
        45,
        43,
        78,
        43,
        76,
        43,
        78,
        57,
        45,
        57,
        76,
        43,
        43,
        76,
    };

    const gpa = std.testing.allocator;

    try std.testing.expectEqual(193050, productOfThreeLeastCommonIds(gpa, &ids));
}

test "part two input" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const ids = try parseFile(io, gpa, "./input.txt");
    defer gpa.free(ids);

    try std.testing.expectEqual(136246968, productOfThreeLeastCommonIds(gpa, ids));
}
