const std = @import("std");
const epoch = std.time.epoch;
const Compile = std.Build.Step.Compile;
const builtin = @import("builtin");

const manifest = @import("build.zig.zon");

comptime {
    const minimum = std.SemanticVersion.parse(manifest.minimum_zig_version) catch
        @compileError("invalid minimum_zig_version in build.zig.zon");
    if (builtin.zig_version.order(minimum) == .lt) @compileError(
        "aoc.zig requires zig " ++ manifest.minimum_zig_version ++ " or newer: https://ziglang.org/download/",
    );
}

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Build Options
    const options = .{
        .year = b.option(epoch.Year, "year", "Puzzle year (default: today, EST)") orelse
            today(b).year,
        .day = b.option(u5, "day", "Puzzle day (default: today, EST)") orelse
            today(b).day,
        .use_llvm = b.option(bool, "use_llvm", "Use LLVM backend for compilation") orelse
            false,
    };

    const puzzle = .{
        .source = b.fmt("src/{d}/day{d}.zig", .{ options.year, options.day }),
        .input = b.fmt("input/{d}/day{d}.txt", .{ options.year, options.day }),
    };

    // Modules and Dependencies
    const dependencies = .{
        .util = b.dependency("util", .{ .target = target, .optimize = optimize }),
    };
    const libaoc_mod = b.createModule(.{
        .root_source_file = b.path("src/libaoc.zig"),
        .target = target,
        .optimize = optimize,
    });
    const problem_mod = b.createModule(.{
        .root_source_file = b.path(puzzle.source),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "libaoc", .module = libaoc_mod }},
    });
    const aoc_mod = b.createModule(.{
        .root_source_file = b.path("src/aoc.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "util", .module = dependencies.util.module("util") },
            .{ .name = "problem", .module = problem_mod },
            .{ .name = "input", .module = b.createModule(.{ .root_source_file = b.path(puzzle.input) }) },
        },
    });
    const setup_mod = b.createModule(.{
        .root_source_file = b.path("tools/setup.zig"),
        .target = b.graph.host,
        .imports = &.{.{ .name = "util", .module = dependencies.util.module("util") }},
    });

    // Targets
    const aoc_bin = b.addExecutable(.{
        .name = "aoc",
        .root_module = aoc_mod,
        .use_llvm = options.use_llvm,
    });
    const aoc_check = b.addExecutable(.{
        .name = "aoc_check",
        .root_module = aoc_mod,
    });
    const problem_test = b.addTest(.{
        .root_module = problem_mod,
        .use_llvm = options.use_llvm,
    });
    const libaoc_test = b.addTest(.{
        .name = "libaoc_test",
        .root_module = libaoc_mod,
        .use_llvm = options.use_llvm,
    });
    const setup_bin = b.addExecutable(.{
        .name = "setup",
        .root_module = setup_mod,
    });

    // Setup
    const setup_step = b.step("setup", "Fetch inputs and create source files for the requested year and day");
    const setup = b.addRunArtifact(setup_bin);
    setup.setCwd(b.path("."));
    setup.addArgs(&.{
        "--year",   b.fmt("{d}", .{options.year}),
        "--day",    b.fmt("{d}", .{options.day}),
        "--source", puzzle.source,
        "--input",  puzzle.input,
    });
    setup_step.dependOn(&setup.step);
    for ([_]*Compile{ aoc_bin, aoc_check, problem_test }) |compile|
        compile.step.dependOn(&setup.step);

    // Install
    b.installArtifact(aoc_bin);

    // Run
    const run_step = b.step("run", "Run the solution");
    const run_aoc = b.addRunArtifact(aoc_bin);
    run_aoc.step.dependOn(b.getInstallStep());
    run_aoc.addPassthruArgs();
    run_step.dependOn(&run_aoc.step);

    // Test
    const test_step = b.step("test", "Run the solution and libaoc tests");
    test_step.dependOn(&b.addRunArtifact(problem_test).step);
    test_step.dependOn(&b.addRunArtifact(libaoc_test).step);

    // Check
    const check_step = b.step("check", "Check that the build artifacts are up-to-date");
    check_step.dependOn(&aoc_check.step);
    for (try solutions(b)) |solution| check_step.dependOn(&b.addTest(.{
        .name = "solution_check",
        .root_module = b.createModule(.{
            .root_source_file = solution,
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "libaoc", .module = libaoc_mod }},
        }),
    }).step);

    // Clean
    const clean_step = b.step("clean", "Remove build artifacts");
    const clean = b.addRunArtifact(dependencies.util.artifact("clean"));
    clean.setCwd(b.path("."));
    clean_step.dependOn(&clean.step);

    // Lint
    const lint_step = b.step("lint", "Run linters and check formatting");
    const lint = b.addRunArtifact(dependencies.util.artifact("lint"));
    lint.setCwd(b.path("."));
    const fmt = b.addFmt(.{
        .paths = &.{ b.path("build.zig"), b.path("build.zig.zon"), b.path("src"), b.path("tools") },
        .check = true,
    });
    lint_step.dependOn(&lint.step);
    lint_step.dependOn(&fmt.step);
}

/// The puzzle date of today: puzzles unlock at midnight EST (UTC-5).
///
/// Observing the clock is a configure-time side effect, which poisons the configure cache.
fn today(b: *std.Build) struct { year: epoch.Year, day: u5 } {
    b.graph.poisonCache();
    const now = std.Io.Clock.real.now(b.graph.io).toSeconds() - 5 * std.time.s_per_hour;
    const seconds: epoch.EpochSeconds = .{ .secs = @intCast(now) };
    const date = seconds.getEpochDay().calculateYearDay();
    return .{ .year = date.year, .day = date.calculateMonthDay().day_index + 1 };
}

/// Every solution in `src/<year>/`.
///
/// Scanning the source tree is a configure-time side effect, which poisons the configure cache.
fn solutions(b: *std.Build) ![]const std.Build.LazyPath {
    b.graph.poisonCache();
    const io = b.graph.io;
    var src = try b.root.openDir(io, "src", .{ .iterate = true });
    defer src.close(io);
    var walker = try src.walk(b.allocator);
    defer walker.deinit(io);

    var list: std.ArrayList(std.Build.LazyPath) = .empty;
    while (try walker.next(io)) |entry| {
        if (entry.depth() != 2 or !std.mem.endsWith(u8, entry.basename, ".zig")) continue;
        const year = std.fs.path.dirname(entry.path).?;
        _ = std.fmt.parseInt(epoch.Year, year, 10) catch continue;
        try list.append(b.allocator, b.path(b.fmt("src/{s}/{s}", .{ year, entry.basename })));
    }
    return list.items;
}
