//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

const Point = struct { i32, i32 };

const CountSquaresError = error{
    InvalidMapCell,
};

const MapCell = enum {
    Tree,
    Empty,
};

pub fn countSquares(gpa: std.mem.Allocator, map: []const u8) !i32 {
    var tree_map: std.AutoHashMap(Point, bool) = .init(gpa);
    defer tree_map.deinit();

    var tree_list: std.ArrayList(Point) = .empty;
    defer tree_list.deinit(gpa);

    var line_iter = std.mem.tokenizeAny(u8, map, "\r\n");

    var line_i: i32 = 0;
    while (line_iter.next()) |line| {
        var col_i: i32 = 0;
        for (line) |char| {
            const map_cell = try parseMapCell(char);

            if (map_cell == MapCell.Tree) {
                try tree_list.append(gpa, .{ col_i, line_i });
                try tree_map.put(.{ col_i, line_i }, true);
            }

            col_i += 1;
        }

        line_i += 1;
    }

    var square_set: std.AutoHashMap([4]Point, bool) = .init(gpa);
    defer square_set.deinit();

    var tree_count: i32 = 0;
    for (0..tree_list.items.len) |index_i| {
        const tree_i = tree_list.items[index_i];

        for (index_i + 1..tree_list.items.len) |index_j| {
            const tree_j = tree_list.items[index_j];

            // if opposite corners
            if (tree_i[0] != tree_j[0] and tree_i[1] != tree_j[1] and @abs(tree_i[0] - tree_j[0]) == @abs(tree_i[1] - tree_j[1])) {
                const corner_k = .{ tree_i[0], tree_j[1] };

                if (tree_map.contains(corner_k)) {
                    const corner_l = .{ tree_j[0], tree_i[1] };

                    if (tree_map.contains(corner_l)) {
                        var square = [_]Point{ tree_i, tree_j, corner_k, corner_l };

                        std.mem.sort(Point, &square, {}, sortPoint);

                        if (!square_set.contains(square)) {
                            tree_count += 1;

                            try square_set.put(square, true);
                        }
                    }
                }
            }
        }
    }

    return tree_count;
}

fn parseMapCell(char: u8) !MapCell {
    if (char == '#') {
        return MapCell.Tree;
    } else if (char == '.' or char == ' ') {
        return MapCell.Empty;
    }

    std.debug.print("HMMM {c}\n", .{char});

    return CountSquaresError.InvalidMapCell;
}

fn sortPoint(_: void, point_a: Point, point_b: Point) bool {
    if (point_a[0] != point_b[0]) {
        return point_a[0] < point_b[0];
    }

    return point_a[1] < point_b[1];
}

fn parseInput(io: std.Io, gpa: std.mem.Allocator, filename: []const u8) ![]u8 {
    const contents = try std.Io.Dir.cwd().readFileAlloc(io, filename, gpa, .unlimited);

    return contents;
}

test "part one test one" {
    const gpa = std.testing.allocator;

    const map =
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ;

    try std.testing.expectEqual(1, countSquares(gpa, map));
}

test "part one test two" {
    const gpa = std.testing.allocator;

    const map =
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    ;

    try std.testing.expectEqual(2, countSquares(gpa, map));
}

test "part one test three" {
    const gpa = std.testing.allocator;

    const map =
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ;

    try std.testing.expectEqual(5, countSquares(gpa, map));
}

test "part one test four" {
    const gpa = std.testing.allocator;

    const map =
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ;

    try std.testing.expectEqual(30, countSquares(gpa, map));
}

test "part one input" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const map = try parseInput(io, gpa, "./input.txt");
    defer gpa.free(map);

    try std.testing.expectEqual(377, countSquares(gpa, map));
}
