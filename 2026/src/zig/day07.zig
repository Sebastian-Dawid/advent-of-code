const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Location = u64;
fn locationFromName(name: []const u8) Location {
    var loc: Location = 0;
    for (name, 0..) |n, i| {
        loc += @as(Location, @intCast(n)) << @as(u6, @intCast(8 * i));
    }
    return loc;
}
fn nameFromLocation(location: Location) [8]u8 {
    var rem = location;
    var i: usize = 0;
    var result: [8]u8 = @splat(0);
    while (rem > 0) : (rem >>= 8) {
        result[i] = @intCast(rem & 0xff);
        i += 1;
    }
    return result;
}

const Description = union(enum) {
    from: struct {
        offset: [2]isize,
        origin: Location,
    },
    between: struct {
        first: Location,
        second: Location,
    },
    at: [2]isize,
    fn parse(definition: []const u8) !struct { Location, Description } {
        var iter = std.mem.splitAny(u8, definition, " ,\n");
        const name = iter.next() orelse return error.MalformedDescription;
        const loc = locationFromName(name);
        _ = iter.next(); // skip 'is'
        const identifier = iter.next() orelse return error.MalformedDescription;
        const desc: Description = switch (identifier[0]) {
            'b' => blk: {
                const first = iter.next() orelse return error.MalformedDescription;
                _ = iter.next(); // skip 'and'
                const second = iter.next() orelse return error.MalformedDescription;
                break :blk .{
                    .between = .{
                        .first = locationFromName(first),
                        .second = locationFromName(second),
                    },
                };
            },
            'a' => blk: {
                const first = iter.next() orelse return error.MalformedDescription;
                const second = iter.next() orelse return error.MalformedDescription;
                break :blk .{
                    .at = .{
                        try std.fmt.parseInt(isize, first, 10),
                        try std.fmt.parseInt(isize, second, 10),
                    },
                };
            },
            '+', '-' => blk: {
                const second = iter.next() orelse return error.MalformedDescription;
                _ = iter.next(); // skip 'from'
                const origin = iter.next() orelse return error.MalformedDescription;
                break :blk .{
                    .from = .{
                        .origin = locationFromName(origin),
                        .offset = .{
                            try std.fmt.parseInt(isize, identifier, 10),
                            try std.fmt.parseInt(isize, second, 10),
                        },
                    },
                };
            },
            else => return error.MalformedDescription,
        };
        return .{ loc, desc };
    }
    pub fn format(
        self: Description,
        writer: *std.Io.Writer,
    ) std.Io.Writer.Error!void {
        switch (self) {
            .from => |from| try writer.print(
                "{},{} from {s}",
                .{ from.offset[0], from.offset[1], &nameFromLocation(from.origin) },
            ),
            .at => |at| try writer.print(
                "at {},{}",
                .{ at[0], at[1] },
            ),
            .between => |between| try writer.print(
                "between {s} and {s}",
                .{ &nameFromLocation(between.first), &nameFromLocation(between.second) },
            ),
        }
    }
};

const Map = std.hash_map.AutoHashMapUnmanaged(Location, Description);

fn resolvePosition(location: Location, map: Map) ![2]isize {
    const desc = map.get(location) orelse return error.LocationDoesNotExist;
    return switch (desc) {
        .at => |at| at,
        .from => |from| blk: {
            const pos: @Vector(2, isize) = try resolvePosition(from.origin, map);
            break :blk pos + @as(@Vector(2, isize), from.offset);
        },
        .between => |between| blk: {
            const pos1: @Vector(2, isize) = try resolvePosition(between.first, map);
            const pos2: @Vector(2, isize) = try resolvePosition(between.second, map);
            break :blk pos1 + (pos2 - pos1) / @as(@Vector(2, isize), .{ 2, 2 });
        },
    };
}

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const file = Io.Dir.cwd().openFile(io, filename, .{}) catch |err| {
        std.log.err("{t}", .{err});
        return 0;
    };
    defer file.close(io);

    var buf: [128]u8 = @splat(0);
    var reader = file.reader(io, &buf);

    var map: Map = .empty;
    defer map.deinit(gpa);
    while (reader.interface.takeDelimiter('\n') catch |err| {
        std.log.err("{t}", .{err});
        return 0;
    }) |line| {
        const loc, const desc = Description.parse(line) catch |err| {
            std.log.err("{t}", .{err});
            return 0;
        };
        map.put(gpa, loc, desc) catch |err| {
            std.log.err("{t}", .{err});
            return 0;
        };
    }

    const pos = resolvePosition(locationFromName("SHOVEL"), map) catch |err| {
        std.log.err("{t}", .{err});
        return 0;
    };

    return @intCast(pos[0] * 1_000_000 + pos[1]);
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) u64 {
    _ = .{ io, gpa, filename };
    return 42;
}
