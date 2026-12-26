const std = @import("std");

const Langs = packed struct {
    assembly: bool = false,
    c: bool = false,
    zig: bool = false,
    fn any(langs: Langs) bool {
        return langs.assembly or langs.c or langs.zig;
    }
};
const ReturnType = enum { u64, u64tuple, string, none };
const TestOutput = union(ReturnType) {
    u64: u64,
    u64tuple: [2]u64,
    string: [:0]const u8,
    none,
};
const Day = struct {
    number: usize = 0,
    langs: Langs = .{},
    outputs: [2]TestOutput,
};
const Tuple = struct { langs: Langs = .{}, outputs: [2]TestOutput = @splat(.{ .u64 = std.math.maxInt(u64) }) };
const days: [12]Tuple = .{
    .{ .langs = .{ .assembly = true, .c = true, .zig = true }, .outputs = .{ .{ .u64 = 186276 }, .{ .u64 = 193050 } } },
    .{ .langs = .{ .c = true }, .outputs = .{ .{ .u64 = 16 }, .{ .u64 = 25 } } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .{ .u64 = 30 }, .{ .u64 = 50 } } },
    .{ .langs = .{ .assembly = true }, .outputs = .{ .{ .u64 = 16 }, .{ .u64 = 29 } } },
    .{ .langs = .{ .c = true }, .outputs = .{ .{ .u64 = 4268 }, .{ .u64 = 35332647 } } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .{ .u64 = 6 }, .none } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .{ .u64tuple = .{ 10185, 13797 } }, .{ .u64tuple = .{ 0, 0 } } } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .{ .string = "dceacbed" }, .{ .string = "edebcaac" } } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .{ .u64 = 1853455 }, .none } },
    .{},
    .{},
    .{},
};

var test_steps: [12]?*std.Build.Step = @splat(null);

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    for (&days, 1..) |d, i| {
        const day: Day = .{
            .number = i,
            .langs = d.langs,
            .outputs = d.outputs,
        };
        if (!day.langs.any()) continue;
        addDay(b, target, optimize, day);
    }

    const test_step = b.step("all", "Run tests for all days.");
    for (&test_steps) |s| {
        if (s) |step| {
            test_step.dependOn(step);
        } else break;
    }
}

fn addDay(
    b: *std.Build,
    target: std.Build.ResolvedTarget,
    optimize: std.builtin.Optimize,
    day: Day,
) void {
    const test_step = b.step(b.fmt("day{:02}", .{day.number}), b.fmt("Run tests for day {:2}.", .{day.number}));

    const zig_mod = b.createModule(.{
        .target = target,
        .optimize = optimize,
    });
    zig_mod.root_source_file = if (day.langs.zig)
        b.path(b.fmt("src/zig/day{:02}.zig", .{day.number}))
    else
        b.path("src/zig/day00.zig");

    const testbed = b.addExecutable(.{
        .name = b.fmt("day{d:02}", .{day.number}),
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            .root_source_file = b.path("src/main.zig"),
            .imports = &.{
                .{ .name = "zig", .module = zig_mod },
            },
        }),
        .linkage = .static,
    });

    const config = b.addOptions();
    config.addOption(usize, "day", day.number);
    config.addOption(Langs, "langs", day.langs);

    switch (day.outputs[0]) {
        .u64 => |v| {
            config.addOption(u64, "part_one", v);
            config.addOption(ReturnType, "part_one_return", .u64);
        },
        .u64tuple => |v| {
            config.addOption([2]u64, "part_one", v);
            config.addOption(ReturnType, "part_one_return", .u64tuple);
        },
        .string => |v| {
            config.addOption([:0]const u8, "part_one", v);
            config.addOption(ReturnType, "part_one_return", .string);
        },
        .none => {
            config.addOption(u64, "part_one", 0);
            config.addOption(ReturnType, "part_one_return", .none);
        },
    }

    switch (day.outputs[1]) {
        .u64 => |v| {
            config.addOption(u64, "part_two", v);
            config.addOption(ReturnType, "part_two_return", .u64);
        },
        .u64tuple => |v| {
            config.addOption([2]u64, "part_two", v);
            config.addOption(ReturnType, "part_two_return", .u64tuple);
        },
        .string => |v| {
            config.addOption([:0]const u8, "part_two", v);
            config.addOption(ReturnType, "part_two_return", .string);
        },
        .none => {
            config.addOption(u64, "part_two", 0);
            config.addOption(ReturnType, "part_two_return", .none);
        },
    }

    config.addOption(
        [:0]const u8,
        "test_path",
        std.fmt.allocPrintSentinel(
            b.graph.arena,
            "../inputs/2026/day{:02}-test",
            .{day.number},
            0,
        ) catch @panic("OOM"),
    );
    testbed.root_module.addOptions("config", config);

    if (day.langs.c) {
        testbed.root_module.addCSourceFile(.{ .file = b.path(b.fmt("src/c/day{:02}.c", .{day.number})) });
        testbed.root_module.link_libc = true;
    }
    if (day.langs.assembly) {
        testbed.root_module.addAssemblyFile(b.path(b.fmt("src/asm/day{:02}.s", .{day.number})));
        testbed.root_module.addAssemblyFile(b.path("src/asm/utils.s"));
    }

    b.installArtifact(testbed);
    const tests = b.addTest(.{ .root_module = testbed.root_module });
    const run_tests = b.addRunArtifact(tests);
    test_steps[day.number - 1] = &run_tests.step;
    test_step.dependOn(&run_tests.step);
}
