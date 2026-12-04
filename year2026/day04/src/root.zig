const std = @import("std");

const Color = enum { Red, Orange, Yellow, Green, Blue, Violet };

const GetTotalRequiredInstructionsError = error{
    InvalidColor,
};

pub fn getTotalRequiredInstructions(gpa: std.mem.Allocator, barcodes: []const u8) !i32 {
    var barcodes_iter = std.mem.tokenizeAny(u8, barcodes, "\r\n");

    var totalInstructions: i32 = 0;
    while (barcodes_iter.next()) |barcode| {
        totalInstructions += try getRequiredInstructions(gpa, barcode);
    }

    return totalInstructions;
}

pub fn getRequiredInstructionsBigBarcode(gpa: std.mem.Allocator, barcode_padded: []const u8) !i32 {
    const barcode = try trimAllWhitespace(gpa, barcode_padded);
    defer gpa.free(barcode);

    return getRequiredInstructions(gpa, barcode);
}

fn getRequiredInstructions(gpa: std.mem.Allocator, barcode: []const u8) !i32 {
    const barcode_mask = try gpa.alloc(?Color, barcode.len);
    defer gpa.free(barcode_mask);

    for (barcode, 0..) |color_char, i| {
        barcode_mask[i] = try parseColor(color_char);
    }

    for (1..barcode_mask.len) |instruction_len| {
        const instruction_sets = try gpa.alloc(std.AutoHashMap(Color, bool), instruction_len);
        defer gpa.free(instruction_sets);
        for (0..instruction_len) |instruction_set_i| {
            instruction_sets[instruction_set_i] = std.AutoHashMap(Color, bool).init(gpa);

            for (std.enums.values(Color)) |color| {
                try instruction_sets[instruction_set_i].put(color, true);
            }
        }
        defer {
            for (0..instruction_len) |instruction_set_i| {
                instruction_sets[instruction_set_i].deinit();
            }
        }

        var is_valid = true;
        for (0..barcode_mask.len) |barcode_mask_i| {
            const instruction_i = barcode_mask_i % instruction_len;

            if (barcode_mask[barcode_mask_i] != null) {
                for (std.enums.values(Color)) |color| {
                    if (color != barcode_mask[barcode_mask_i]) {
                        _ = instruction_sets[instruction_i].remove(color);
                    }
                }

                if (instruction_sets[instruction_i].count() == 0) {
                    is_valid = false;
                    break;
                }
            }
        }

        if (is_valid) {
            return @intCast(instruction_len);
        }
    }

    return @intCast(barcode.len);
}

fn trimAllWhitespace(gpa: std.mem.Allocator, a_padded: []const u8) ![]const u8 {
    var list: std.ArrayList(u8) = .empty;

    for (a_padded) |c| {
        if (!std.ascii.isWhitespace(c)) {
            try list.append(gpa, c);
        }
    }

    return list.toOwnedSlice(gpa);
}

fn buildColorsFromInstructions(gpa: std.mem.Allocator, instruction: []const Color, barcode_length: usize) ![]const Color {
    var barcode = try gpa.alloc(Color, barcode_length);

    const repeat_count = barcode_length / instruction.len;
    var pos: usize = 0;

    for (0..repeat_count) |_| {
        @memcpy(barcode[pos .. pos + instruction.len], instruction);
        pos += instruction.len;
    }

    while (pos < barcode_length) {
        barcode[pos] = instruction[pos % instruction.len];
        pos += 1;
    }

    return barcode;
}

fn isValidBarcodeColors(mask: []const ?Color, barcode_color: []const Color) bool {
    if (mask.len != barcode_color.len) {
        return false;
    }

    for (0..mask.len) |color_i| {
        if (mask[color_i] != null and mask[color_i] != barcode_color[color_i]) {
            return false;
        }
    }

    return true;
}

fn parseColor(color_char: u8) !?Color {
    if (color_char == 'r') {
        return Color.Red;
    } else if (color_char == 'o') {
        return Color.Orange;
    } else if (color_char == 'y') {
        return Color.Yellow;
    } else if (color_char == 'g') {
        return Color.Green;
    } else if (color_char == 'b') {
        return Color.Blue;
    } else if (color_char == 'v') {
        return Color.Violet;
    } else if (color_char == '?') {
        return null;
    }

    std.debug.print("HMM '{c}'\n", .{color_char});

    return GetTotalRequiredInstructionsError.InvalidColor;
}

fn sortInstructionsAscLength(_: void, a: []const Color, b: []const Color) std.math.Order {
    return std.math.order(a.len, b.len);
}

fn parseInstructions(io: std.Io, gpa: std.mem.Allocator, filename: []const u8) ![]const u8 {
    return try std.Io.Dir.cwd().readFileAlloc(io, filename, gpa, .unlimited);
}

test "isValidBarcodeColors should return true for unknown" {
    try std.testing.expectEqual(true, isValidBarcodeColors(&.{ null, Color.Red, Color.Violet }, &.{ Color.Red, Color.Red, Color.Violet }));
}

test "isValidBarcodeColors should return false for differeing colors" {
    try std.testing.expectEqual(false, isValidBarcodeColors(&.{ null, Color.Red, Color.Violet }, &.{ Color.Blue, Color.Green, Color.Violet }));
}

test "parseColor should return red" {
    try std.testing.expectEqual(Color.Red, parseColor('r'));
}

test "parseColor should return null for ?" {
    try std.testing.expectEqual(null, parseColor('?'));
}

test "part one test one" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(3, getRequiredInstructions(gpa, "rgbrgbrgbr"));
}

test "part one test two" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(2, getRequiredInstructions(gpa, "?rv"));
}

test "part one test three" {
    const gpa = std.testing.allocator;

    const barcodes =
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ;

    try std.testing.expectEqual(16, getTotalRequiredInstructions(gpa, barcodes));
}

test "part one input" {
    const gpa = std.testing.allocator;
    const io = std.testing.io;

    const barcodes = try parseInstructions(io, gpa, "./input.txt");
    defer gpa.free(barcodes);

    try std.testing.expectEqual(7973, getTotalRequiredInstructions(gpa, barcodes));
}

test "trimAllWhitespace trims whitespace between elements" {
    const gpa = std.testing.allocator;

    const padded =
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    ;

    const trimmed = "rro???g?g?????r???????g???yy?v?o???vb?g???y??v?or????r?o????????r??v?r";
    const result = try trimAllWhitespace(gpa, padded);
    defer gpa.free(result);

    try std.testing.expectEqualStrings(trimmed, result);
}

test "part two test on" {
    const gpa = std.testing.allocator;

    const barcode_padded =
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    ;

    try std.testing.expectEqual(16, getRequiredInstructionsBigBarcode(gpa, barcode_padded));
}

// test "part two input" {
//     const io = std.testing.io;
//     const gpa = std.testing.allocator;

//     const barcode_padded = try parseInstructions(io, gpa, "./input.txt");
//.    defer gpa.free(barcode_padded);

//     try std.testing.expectEqual(1919, getRequiredInstructionsBigBarcode(gpa, barcode_padded));
// }
