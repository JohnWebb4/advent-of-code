const std = @import("std");

const LargerThanPreviousWindowError = error{
    OutOfBounds,
};

pub fn largerThanPrevious(measurements: []const i32) i32 {
    var prev: ?i32 = null;
    var count: i32 = 0;

    for (measurements) |measurement| {
        if (prev != null) {
            if (measurement > prev.?) {
                count += 1;
            }
        }

        prev = measurement;
    }

    return count;
}

pub fn largerThanPreviousWindow(window_size: usize, measurements: []const i32) !i32 {
    if (measurements.len < window_size + 1) {
        return LargerThanPreviousWindowError.OutOfBounds;
    }

    var prev_window: i32 = 0;
    var current_window: i32 = 0;
    for (0..window_size) |i| {
        prev_window += measurements[i];
        current_window += measurements[i + 1];
    }
    var count: i32 = 0;

    for (1..(measurements.len - window_size + 1)) |i| {
        if (prev_window < current_window) {
            count += 1;
        }

        if (i != (measurements.len - window_size)) {
            prev_window -= measurements[i - 1];
            prev_window += measurements[i + window_size - 1];
            current_window -= measurements[i];
            current_window += measurements[i + window_size];
        }
    }

    return count;
}

pub fn parseInput(io: std.Io, gpa: std.mem.Allocator) ![]const i32 {
    const contents = try std.Io.Dir.cwd().readFileAlloc(io, "./testing/input.txt", gpa, .unlimited);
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

test "part one test one" {
    const input = [_]i32{
        199,
        200,
        208,
        210,
        200,
        207,
        240,
        269,
        260,
        263,
    };

    try std.testing.expect(largerThanPrevious(&input) == 7);
}

test "part one input" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;

    const input = try parseInput(io, gpa);
    defer gpa.free(input);

    try std.testing.expect(largerThanPrevious(input) != 1121);

    try std.testing.expectEqual(1709, largerThanPrevious(input));
}

test "part two test one" {
    const input = [_]i32{
        199,
        200,
        208,
        210,
        200,
        207,
        240,
        269,
        260,
        263,
    };

    try std.testing.expectEqual(5, largerThanPreviousWindow(3, &input));
}

test "part two input" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;

    const input = try parseInput(io, gpa);
    defer gpa.free(input);

    try std.testing.expectEqual(1761, largerThanPreviousWindow(3, input));
}
