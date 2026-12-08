const std = @import("std");
const Io = std.Io;

const problem = @import("problem");
const input = @embedFile("input");

pub fn main(init: std.process.Init) !void {
    var buffer: [4096]u8 = undefined;
    var stdout: Io.File.Writer = .init(.stdout(), init.io, &buffer);
    const out = &stdout.interface;

    inline for (.{ problem.part1, problem.part2 }) |part| {
        if (try part(init.io, init.gpa, input)) |solution|
            try out.print(if (@TypeOf(solution) == []const u8) "{s}\n" else "{any}\n", .{solution});
    }

    try out.flush();
}
