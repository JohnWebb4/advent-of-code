//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

fn parseInput(io: std.Io, gpa: std.mem.Allocator, filename: []const u8) ![]u8 {
    const contents = try std.Io.Dir.cwd().readFileAlloc(io, filename, gpa, .unlimited);

    return contents;
}

test "basic add functionality" {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const contents = try parseInput(io, gpa, "./input.txt");
    defer gpa.free(contents);

    try std.testing.expectEqualStrings(contents, "hello world");
}
