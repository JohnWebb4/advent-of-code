//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

const DistanceTraveledError = error{
    InvalidWaypoint,
};

const Waypoint = enum(i32) { Red = 0, Orange = 1, Yellow = 2, Green = 3, Blue = 4, Violet = 5 };
const num_waypoints = 6;

pub fn getDistanceTraveled(program: []const u8) !u32 {
    var current_pos: u8 = 'r';
    var distance: u32 = 0;

    for (program) |waypoint| {
        const current_value = @backingInt(try getWaypoint(current_pos));
        var next_value = @backingInt(try getWaypoint(waypoint));

        if (next_value <= current_value) {
            next_value += num_waypoints;
        }

        distance += @abs(next_value - current_value);

        current_pos = waypoint;
    }

    return distance;
}

pub fn getDistanceRearranged(gpa: std.mem.Allocator, program: []const u8) !u32 {
    var char_map: std.AutoHashMap(Waypoint, usize) = .init(gpa);
    defer char_map.deinit();

    for (program) |waypoint_char| {
        const waypoint = try getWaypoint(waypoint_char);
        const waypoint_count = char_map.get(waypoint) orelse 0;
        try char_map.put(waypoint, waypoint_count + 1);
    }

    var rearranged_program_list: std.ArrayList(u8) = .empty;

    const reverse_ordered_waypoints: []const Waypoint = &.{
        Waypoint.Red,
        Waypoint.Violet,
        Waypoint.Blue,
        Waypoint.Green,
        Waypoint.Yellow,
        Waypoint.Orange,
    };

    for (reverse_ordered_waypoints) |waypoint| {
        if (char_map.get(waypoint)) |waypoint_count| {
            const waypoint_char = try getWaypointChar(waypoint);
            try rearranged_program_list.appendNTimes(gpa, waypoint_char, waypoint_count);
        }
    }

    const rearranged_program = try rearranged_program_list.toOwnedSlice(gpa);
    defer gpa.free(rearranged_program);

    return getDistanceTraveled(rearranged_program);
}

fn getWaypointChar(waypoint: Waypoint) !u8 {
    if (waypoint == Waypoint.Red) {
        return 'r';
    } else if (waypoint == Waypoint.Orange) {
        return 'o';
    } else if (waypoint == Waypoint.Yellow) {
        return 'y';
    } else if (waypoint == Waypoint.Green) {
        return 'g';
    } else if (waypoint == Waypoint.Blue) {
        return 'b';
    } else if (waypoint == Waypoint.Violet) {
        return 'v';
    }

    return DistanceTraveledError.InvalidWaypoint;
}

fn getWaypoint(waypoint_char: u8) !Waypoint {
    if (waypoint_char == 'r') {
        return Waypoint.Red;
    } else if (waypoint_char == 'o') {
        return Waypoint.Orange;
    } else if (waypoint_char == 'y') {
        return Waypoint.Yellow;
    } else if (waypoint_char == 'g') {
        return Waypoint.Green;
    } else if (waypoint_char == 'b') {
        return Waypoint.Blue;
    } else if (waypoint_char == 'v') {
        return Waypoint.Violet;
    }

    return DistanceTraveledError.InvalidWaypoint;
}

fn parseProgram(io: std.Io, gpa: std.mem.Allocator, filename: []const u8) ![]const u8 {
    const contents = try std.Io.Dir.cwd().readFileAlloc(io, filename, gpa, .unlimited);

    return contents;
}

test "part one test one" {
    try std.testing.expectEqual(16, getDistanceTraveled("obbvb"));
}

test "part one test two" {
    try std.testing.expectEqual(11, getDistanceTraveled("roygbv"));
}

test "part one test three" {
    try std.testing.expectEqual(30, getDistanceTraveled("vbgyor"));
}

test "part one test four" {
    try std.testing.expectEqual(35, getDistanceTraveled("vvvvvv"));
}

test "part one input" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const program = try parseProgram(io, gpa, "./input.txt");
    defer gpa.free(program);

    try std.testing.expectEqual(3672, getDistanceTraveled(program));
}

test "part two test on" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(32, getDistanceRearranged(gpa, "rybryb"));
}

test "part two test two" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(33, getDistanceRearranged(gpa, "vrvbvg"));
}

test "part two test three" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(55, getDistanceRearranged(gpa, "groovyyoyo"));
}

test "part two test four" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(103, getDistanceRearranged(gpa, "roygbvroygbvroygbv"));
}

test "part two input" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const program = try parseProgram(io, gpa, "./input.txt");
    defer gpa.free(program);

    try std.testing.expectEqual(5959, getDistanceRearranged(gpa, program));
}
