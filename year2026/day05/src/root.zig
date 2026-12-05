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
    digit: u8,
};

const ToOctal = struct {
    type: ButtonType = ButtonType.ToOctal,
};

const Backspace = struct {
    type: ButtonType = ButtonType.Backspace,
};

const Button = union { display: ButtonDisplay, multiply: ButtonMultiply, divide: ButtonDivide, replace: ButtonReplace, to_octal: ToOctal, backspace: Backspace };

// pub fn sumOfEveryNumberReachableByThreeButtons(buttons_string: []const u8) i32 {
//     return 0;
// }

// fn pressButton(start: i32, button: Button) i32 {
//     return 0;
// }

fn parseButtons(gpa: std.mem.Allocator, buttons_string: []const u8) ![]const Button {
    var button_iter = std.mem.tokenizeAny(u8, buttons_string, " ");

    var button_list: std.ArrayList(Button) = .empty;
    defer button_list.deinit(gpa);

    var regexDisplay = try Regex.compile(gpa, "\\[(\\d)\\]");
    defer regexDisplay.deinit();

    var regexMultiply = try Regex.compile(gpa, "\\[\\*(\\d+)\\]");
    defer regexMultiply.deinit();

    var regexDivide = try Regex.compile(gpa, "\\[\\/(\\d+)\\]");
    defer regexDivide.deinit();

    while (button_iter.next()) |button_string| {
        if (try regexDisplay.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const button_capture = match.captures[0];
            const button_digit = button_capture[0] - '0';

            try button_list.append(gpa, Button{ .display = ButtonDisplay{ .digit = button_digit } });
        } else if (try regexMultiply.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const button_capture = match.captures[0];
            const button_value = try std.fmt.parseInt(i32, button_capture, 10);

            try button_list.append(gpa, Button{ .multiply = ButtonMultiply{ .value = button_value } });
        } else if (try regexDivide.find(button_string)) |match| {
            var mut_match = match;
            defer mut_match.deinit(gpa);

            const button_capture = match.captures[0];
            const button_value = try std.fmt.parseInt(i32, button_capture, 10);

            try button_list.append(gpa, Button{ .divide = ButtonDivide{ .value = button_value } });
        }
    }

    return button_list.toOwnedSlice(gpa);
}

test "parseButtons reads all buttons" {
    const gpa = std.testing.allocator;

    const button = try parseButtons(gpa, "[9] [*9] [/2] [1->9] [oct] [bksp]");
    defer gpa.free(button);

    try std.testing.expectEqualDeep(ButtonDisplay{
        .digit = 9,
    }, button[0].display);

    try std.testing.expectEqualDeep(ButtonMultiply{
        .value = 9,
    }, button[1].multiply);

    try std.testing.expectEqualDeep(ButtonDivide{
        .value = 2,
    }, button[2].divide);
}
