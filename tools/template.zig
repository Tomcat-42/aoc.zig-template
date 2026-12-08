const std = @import("std");
const Allocator = std.mem.Allocator;
const Io = std.Io;

pub fn part1(io: Io, allocator: Allocator, input: []const u8) !?i64 {
    _ = .{ io, allocator, input };
    return null;
}

pub fn part2(io: Io, allocator: Allocator, input: []const u8) !?i64 {
    _ = .{ io, allocator, input };
    return null;
}

test "problem" {
    const io = std.testing.io;
    const allocator = std.testing.allocator;
    const input =
        \\
    ;

    try std.testing.expectEqual(null, try part1(io, allocator, input));
    try std.testing.expectEqual(null, try part2(io, allocator, input));
}
