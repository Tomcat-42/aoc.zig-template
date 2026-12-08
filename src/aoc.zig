const std = @import("std");

const problem = @import("problem");
const util = @import("util");
const input = @embedFile("input");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    stdio.init(io);
    const out = stdio.out();

    var part1 = io.async(problem.part1, .{ io, init.gpa, input });
    defer _ = part1.cancel(io) catch null;
    var part2 = io.async(problem.part2, .{ io, init.gpa, input });
    defer _ = part2.cancel(io) catch null;

    inline for (.{ &part1, &part2 }) |part| {
        if (try part.await(io)) |solution|
            try out.print(if (@TypeOf(solution) == []const u8) "{s}\n" else "{any}\n", .{solution});
        try out.flush();
    }
}

var stdio: util.io.Stdio(4096) = undefined;
