const std = @import("std");
const config = @import("config");
const day = config.day;
const langs = config.langs;

const expect = std.testing.expectEqual;

// Load zig implementation if it exsists
const zig = @import("zig");

const PartOneReturn = switch (config.part_one_return) {
    .none, .u64 => u64,
    .u64tuple => [2]u64,
    .string => [*c]const u8,
};

const PartTwoReturn = switch (config.part_two_return) {
    .none, .u64 => u64,
    .u64tuple => [2]u64,
    .string => [*c]const u8,
};

// decleare foreign functions (ASM, C)
extern fn asmPartOne(filename: [*c]const u8) PartOneReturn;
extern fn asmPartTwo(filename: [*c]const u8) PartTwoReturn;

extern fn cPartOne(filename: [*c]const u8) PartOneReturn;
extern fn cPartTwo(filename: [*c]const u8) PartTwoReturn;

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
            std.log.err("usage: day{:02} INPUT LANG", .{day});
            std.process.exit(1);
        }
    };

    var pt1: PartOneReturn = undefined;
    var pt2: PartTwoReturn = undefined;
    switch (lang) {
        .assembly => if (comptime langs.assembly) {
            pt1 = asmPartOne(infile.ptr);
            pt2 = asmPartTwo(infile.ptr);
        } else std.log.info("Day {} not implemented in Assembly.", .{day}),
        .c => if (comptime langs.c) {
            pt1 = cPartOne(infile.ptr);
            pt2 = cPartTwo(infile.ptr);
        } else std.log.info("Day {} not implemented in C.", .{day}),
        .zig => if (comptime langs.zig) {
            pt1 = zig.partOne(init.io, init.arena.allocator(), infile);
            pt2 = zig.partTwo(init.io, init.arena.allocator(), infile);
        } else std.log.info("Day {} not implemented in Zig.", .{day}),
    }

    std.log.info("Part 1: " ++ switch (comptime config.part_one_return) {
        .none, .u64 => "{}",
        .u64tuple => "{any}",
        .string => "{s}",
    }, .{pt1});
    std.log.info("Part 2: " ++ switch (comptime config.part_two_return) {
        .none, .u64 => "{}",
        .u64tuple => "{any}",
        .string => "{s}",
    }, .{pt2});
}

test "Part 1" {
    const val = @as(PartOneReturn, config.part_one);
    switch (comptime config.part_one_return) {
        .u64, .u64tuple => {
            if (comptime langs.assembly) {
                try expect(val, asmPartOne(config.test_path.ptr));
            }
            if (comptime langs.c) {
                try expect(val, cPartOne(config.test_path.ptr));
            }
            if (comptime langs.zig) {
                try expect(val, zig.partOne(std.testing.io, std.testing.allocator, config.test_path));
            }
        },
        .string => {
            if (comptime langs.assembly) {
                const actual = asmPartOne(config.test_path.ptr);
                try std.testing.expectEqualSlices(u8, config.part_one, std.mem.span(actual));
            }
            if (comptime langs.c) {
                const actual = cPartOne(config.test_path.ptr);
                try std.testing.expectEqualSlices(u8, config.part_one, std.mem.span(actual));
            }
            if (comptime langs.zig) {
                const actual = std.mem.span(zig.partOne(std.testing.io, std.testing.allocator, config.test_path));
                defer std.testing.allocator.free(actual);
                try std.testing.expectEqualSlices(u8, config.part_one, actual);
            }
        },
        .none => {},
    }
}

test "Part 2" {
    const val = @as(PartTwoReturn, config.part_two);
    switch (comptime config.part_two_return) {
        .u64, .u64tuple => {
            if (comptime langs.assembly) {
                try expect(val, asmPartTwo(config.test_path.ptr));
            }
            if (comptime langs.c) {
                try expect(val, cPartTwo(config.test_path.ptr));
            }
            if (comptime langs.zig) {
                try expect(val, zig.partTwo(std.testing.io, std.testing.allocator, config.test_path));
            }
        },
        .string => {
            if (comptime langs.assembly) {
                const actual = asmPartTwo(config.test_path.ptr);
                try std.testing.expectEqualSlices(u8, config.part_two, std.mem.span(actual));
            }
            if (comptime langs.c) {
                const actual = cPartTwo(config.test_path.ptr);
                try std.testing.expectEqualSlices(u8, config.part_two, std.mem.span(actual));
            }
            if (comptime langs.zig) {
                const actual = std.mem.span(zig.partTwo(std.testing.io, std.testing.allocator, config.test_path));
                defer std.testing.allocator.free(actual);
                try std.testing.expectEqualSlices(u8, config.part_two, actual);
            }
        },
        .none => {},
    }
}
