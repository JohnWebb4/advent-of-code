//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

const Regex = @import("regex").Regex;

const ButtonType = enum {
    Display,
    Multiply,
    Divide,
    Replace,
    ToOctal,
    Backspace,
};

const ButtonDisplay = struct {
    type: ButtonType = ButtonType.Display,
    digit: u8,
};

const ButtonMultiply = struct {
    type: ButtonType = ButtonType.Multiply,
    value: i32,
};

const ButtonDivide = struct {
    type: ButtonType = ButtonType.Divide,
    value: i32,
};

const ButtonReplace = struct {
    type: ButtonType = ButtonType.Replace,
    source_digit: u8,
    target_digit: u8,
};

const ButtonToOctal = struct {
    type: ButtonType = ButtonType.ToOctal,
};

const ButtonBackspace = struct {
    type: ButtonType = ButtonType.Backspace,
};

const Button = union(enum) { display: ButtonDisplay, multiply: ButtonMultiply, divide: ButtonDivide, replace: ButtonReplace, to_octal: ButtonToOctal, backspace: ButtonBackspace };

const SumOfEveryNumberReachableByThreeButtonsError = error{
    InvalidButton,
};

pub fn sumOfEveryNumberReachableByThreeButtons(gpa: std.mem.Allocator, buttons_string: []const u8) !i32 {
    const buttons = try parseButtons(gpa, buttons_string);
    defer gpa.free(buttons);

    var number_set: std.AutoHashMap(i32, bool) = .init(gpa);

    for (buttons) |button_1| {
        for (buttons) |button_2| {
            for (buttons) |button_3| {
                var value: i32 = 0;
                value = try press_button(value, button_1);
                value = try press_button(value, button_2);
                value = try press_button(value, button_3);

                try number_set.put(value, true);
            }
        }
    }

    var sum_of_numbers: i32 = 0;
    var number_set_iter = number_set.iterator();
    while (number_set_iter.next()) |entry| {
        sum_of_numbers += entry.key_ptr.*;
    }

    return sum_of_numbers;
}

fn press_button(value: i32, button: Button) !i32 {
    return switch (button) {
        .backspace => press_backspace(value),
        .display => |n| press_display(value, n.digit),
        .divide => |n| press_divide(value, n.value),
        .multiply => |n| press_multiply(value, n.value),
        .replace => |n| try press_replace(value, n.source_digit, n.target_digit),
        .to_octal => try press_to_octal(value),
    };
}

fn press_backspace(value: i32) i32 {
    return @divFloor(value, 10);
}

fn press_display(value: i32, digit: u8) i32 {
    return (value * 10) + (digit - '0');
}

fn press_divide(value: i32, dividend: i32) i32 {
    return @divFloor(value, dividend);
}

fn press_multiply(value: i32, factor: i32) i32 {
    return value * factor;
}

fn press_replace(value: i32, source_digit: u8, target_digit: u8) !i32 {
    var buf: [20]u8 = undefined;

    const str = try std.mem.print(&buf, "{d}", .{value});

    std.debug.print("HMMM '{s}, {c} {c}\n'", .{ str, source_digit, target_digit });

    return std.fmt.parseInt(i32, str, 10);
}

fn press_to_octal(value: i32) !i32 {
    var buf: [20]u8 = undefined;

    const str = try std.mem.print(&buf, "{o}", .{value});

    return std.fmt.parseInt(i32, str, 10);
}

fn parseButtons(gpa: std.mem.Allocator, buttons_string: []const u8) ![]const Button {
    var button_iter = std.mem.tokenizeAny(u8, buttons_string, " ");

    var button_list: std.ArrayList(Button) = .empty;
    defer button_list.deinit(gpa);

    var regex_display = try Regex.compile(gpa, "\\[(\\d)\\]");
    defer regex_display.deinit();

    var regex_multiply = try Regex.compile(gpa, "\\[\\*(\\d+)\\]");
    defer regex_multiply.deinit();

    var regex_divide = try Regex.compile(gpa, "\\[\\/(\\d+)\\]");
    defer regex_divide.deinit();

    var regex_replace = try Regex.compile(gpa, "\\[(\\d)->(\\d)\\]");
    defer regex_replace.deinit();

    var regex_to_octal = try Regex.compile(gpa, "\\[oct\\]");
    defer regex_to_octal.deinit();

    var regex_backspace = try Regex.compile(gpa, "\\[bksp\\]");
    defer regex_backspace.deinit();

    while (button_iter.next()) |button_string| {
        if (try regex_display.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const button_capture = match.captures[0];
            const button_digit = button_capture[0];

            try button_list.append(gpa, Button{ .display = ButtonDisplay{ .digit = button_digit } });
        } else if (try regex_multiply.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const button_capture = match.captures[0];
            const button_value = try std.fmt.parseInt(i32, button_capture, 10);

            try button_list.append(gpa, Button{ .multiply = ButtonMultiply{ .value = button_value } });
        } else if (try regex_divide.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const button_capture = match.captures[0];
            const button_value = try std.fmt.parseInt(i32, button_capture, 10);

            try button_list.append(gpa, Button{ .divide = ButtonDivide{ .value = button_value } });
        } else if (try regex_replace.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const source_capture = match.captures[0];
            const source_digit = source_capture[0];

            const target_capture = match.captures[1];
            const target_digit = target_capture[0];

            try button_list.append(gpa, Button{ .replace = ButtonReplace{ .source_digit = source_digit, .target_digit = target_digit } });
        } else if (try regex_to_octal.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            try button_list.append(gpa, Button{ .to_octal = ButtonToOctal{} });
        } else if (try regex_backspace.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            try button_list.append(gpa, Button{ .backspace = ButtonBackspace{} });
        } else {
            return SumOfEveryNumberReachableByThreeButtonsError.InvalidButton;
        }
    }

    return button_list.toOwnedSlice(gpa);
}

test "parseButtons reads all buttons" {
    const gpa = std.testing.allocator;

    const buttons = try parseButtons(gpa, "[9] [*9] [/2] [1->9] [oct] [bksp]");
    defer gpa.free(buttons);

    try std.testing.expectEqualDeep(ButtonDisplay{
        .digit = 9,
    }, buttons[0].display);

    try std.testing.expectEqualDeep(ButtonMultiply{
        .value = 9,
    }, buttons[1].multiply);

    try std.testing.expectEqualDeep(ButtonDivide{
        .value = 2,
    }, buttons[2].divide);

    try std.testing.expectEqualDeep(ButtonReplace{
        .source_digit = '1',
        .target_digit = '9',
    }, buttons[3].replace);

    try std.testing.expectEqualDeep(ButtonToOctal{}, buttons[4].to_octal);

    try std.testing.expectEqualDeep(ButtonBackspace{}, buttons[5].backspace);
}

test "part one test one" {
    const gpa = std.testing.allocator;

    try std.testing.expectEqual(4268, sumOfEveryNumberReachableByThreeButtons(gpa, "[9] [*9] [/2] [1->9] [oct] [bksp]"));
}
