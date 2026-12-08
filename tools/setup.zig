//! Sets up a puzzle: scaffolds its solution from `template.zig` and fetches its
//! input, authenticated by the `AOC_SESSION_TOKEN` environment variable.
//! Existing files are left untouched.
//!
//! ```
//! setup --year <year> --day <day> --source <path> --input <path>
//! ```

const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const process = std.process;
const http = std.http;
const epoch = std.time.epoch;

const util = @import("util");
const cli = util.cli;

const template = @embedFile("template.zig");

const Params = struct {
    year: epoch.Year,
    day: u5,
    source: []const u8,
    input: []const u8,

    pub const usage =
        \\usage: setup --year <year> --day <day> --source <path> --input <path>
    ;
};

pub fn main(init: process.Init) !void {
    const io = init.io;
    const allocator = init.arena.allocator();

    const args = cli.parse(Params, @constCast(try init.minimal.args.toSlice(allocator)), allocator) catch
        process.fatal(Params.usage, .{});

    if (missing(io, args.source)) create(io, args.source, template) catch |err|
        process.fatal("unable to create '{s}': {t}", .{ args.source, err });

    if (missing(io, args.input)) {
        const token = init.environ_map.get("AOC_SESSION_TOKEN") orelse
            process.fatal("unable to fetch '{s}': AOC_SESSION_TOKEN is not set", .{args.input});
        const input = try fetch(io, allocator, args.year, args.day, token);
        create(io, args.input, input) catch |err|
            process.fatal("unable to create '{s}': {t}", .{ args.input, err });
    }
}

fn missing(io: Io, path: []const u8) bool {
    Io.Dir.cwd().access(io, path, .{}) catch return true;
    return false;
}

/// Atomically creates `path`, along with its parent directories, holding `bytes`.
fn create(io: Io, path: []const u8, bytes: []const u8) !void {
    var file = try Io.Dir.cwd().createFileAtomic(io, path, .{ .make_path = true });
    defer file.deinit(io);
    try file.file.writeStreamingAll(io, bytes);
    try file.link(io);
}

/// Downloads the puzzle input on behalf of the session `token`.
fn fetch(io: Io, allocator: Allocator, year: epoch.Year, day: u5, token: []const u8) ![]const u8 {
    const url = try allocator.print("https://adventofcode.com/{d}/day/{d}/input", .{ year, day });
    const cookie = try allocator.print("session={s}", .{token});

    var client: http.Client = .{ .io = io, .allocator = allocator };
    defer client.deinit();

    var body: Io.Writer.Allocating = .init(allocator);
    const response = client.fetch(.{
        .location = .{ .url = url },
        // Unlike `extra_headers`, these are not forwarded to other hosts on redirect.
        .privileged_headers = &.{.{ .name = "cookie", .value = cookie }},
        .response_writer = &body.writer,
    }) catch |err| process.fatal("unable to fetch '{s}': {t}", .{ url, err });

    if (response.status != .ok) process.fatal("unable to fetch '{s}': {d} {s}\n{s}", .{
        url,
        @backingInt(response.status),
        response.status.phrase() orelse "",
        std.mem.trimEnd(u8, body.written(), "\n"),
    });

    return body.written();
}
