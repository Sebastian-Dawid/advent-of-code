const std = @import("std");
const config = @import("config");
const day = config.day;

const expect = std.testing.expect;

// Load zig implementation if it exsists
const zig = @import("zig");

// decleare foreign functions (ASM, C)
extern fn asmPartOne(filename: [*c]const u8) u64;
extern fn asmPartTwo(filename: [*c]const u8) u64;

extern fn cPartOne(filename: [*c]const u8) u64;
extern fn cPartTwo(filename: [*c]const u8) u64;

const Lang = enum { assembly, c, zig };

pub fn main(init: std.process.Init) !void {
    const infile, const lang = blk: {
        var iterator = init.minimal.args.iterateAllocator(init.gpa) catch {
            std.log.err("Ran out of memory while parsing command line arguments.", .{});
            std.process.exit(1);
        };
        defer iterator.deinit();
        _ = iterator.next();

        var infile: ?[:0]const u8 = null;
        var lang: ?Lang = null;
        var count: usize = 0;
        while (iterator.next()) |arg| {
            switch (count) {
                0 => infile = arg,
                1 => lang = std.meta.stringToEnum(Lang, arg),
                else => {},
            }
            count += 1;
        }
        if (lang) |l| {
            break :blk .{ infile.?, l };
        } else {
            std.log.err("usage: day{:02} INPUT LANG", .{day.number});
            std.process.exit(1);
        }
    };

    switch (lang) {
        .assembly => if (comptime day.langs.assembly) {
            std.log.info("Part 1: {}", .{asmPartOne(infile.ptr)});
            std.log.info("Part 2: {}", .{asmPartTwo(infile.ptr)});
        } else std.log.info("Day {} not implemented in Assembly.", .{day.number}),
        .c => if (comptime day.langs.assembly) {
            std.log.info("Part 1: {}", .{cPartOne(infile.ptr)});
            std.log.info("Part 2: {}", .{cPartTwo(infile.ptr)});
        } else std.log.info("Day {} not implemented in C.", .{day.number}),
        .zig => if (comptime day.langs.zig) {
            std.log.info("Part 1: {}", .{zig.partOne(infile)});
            std.log.info("Part 2: {}", .{zig.partTwo(infile)});
        } else std.log.info("Day {} not implemented in Zig.", .{day.number}),
    }
}

test {
    // run tests here
    if (comptime day.langs.assembly) {
        try expect(asmPartOne(config.test_path.ptr) == day.outputs.part_one);
        try expect(asmPartTwo(config.test_path.ptr) == day.outputs.part_two);
    }
    if (comptime day.langs.c) {
        try expect(cPartOne(config.test_path.ptr) == day.outputs.part_one);
        try expect(cPartTwo(config.test_path.ptr) == day.outputs.part_two);
    }
    if (comptime day.langs.zig) {
        try expect(zig.partOne(config.test_path) == day.outputs.part_one);
        try expect(zig.partTwo(config.test_path) == day.outputs.part_two);
    }
}
