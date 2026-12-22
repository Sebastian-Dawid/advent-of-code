const std = @import("std");

const Langs = packed struct {
    assembly: bool = false,
    c: bool = false,
    zig: bool = false,
    fn any(langs: Langs) bool {
        return langs.assembly or langs.c or langs.zig;
    }
};
const TestOutputs = struct {
    part_one: u64 = 42,
    part_two: u64 = 42,
};
const Day = struct {
    number: usize = 0,
    langs: Langs = .{},
    outputs: TestOutputs = .{},
};
const Tuple = struct { langs: Langs = .{}, outputs: TestOutputs = .{} };
const days: [12]Tuple = .{
    .{ .langs = .{ .assembly = true, .c = true, .zig = true }, .outputs = .{ .part_one = 186276, .part_two = 193050 } },
    .{ .langs = .{ .c = true }, .outputs = .{ .part_one = 16, .part_two = 25 } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .part_one = 30, .part_two = 50 } },
    .{ .langs = .{ .assembly = true }, .outputs = .{ .part_one = 16, .part_two = 29 } },
    .{ .langs = .{ .c = true }, .outputs = .{ .part_one = 4268, .part_two = 35332647 } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .part_one = 6, .part_two = 0 } },
    .{ .langs = .{ .zig = true }, .outputs = .{ .part_one = 10185 * 1_000_000 + 13797, .part_two = 0 } },
    .{},
    .{},
    .{},
    .{},
    .{},
};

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
    config.addOption(Day, "day", day);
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
    test_step.dependOn(&run_tests.step);
}
