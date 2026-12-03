const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Map = struct {
    allocator: Allocator,
    indices: []usize,
    data: []u8,
    width: usize,
    height: usize,

    fn init(io: Io, gpa: Allocator, filename: []const u8) !Map {
        const file = try Io.Dir.cwd().openFile(io, filename, .{});
        defer file.close(io);
        const stat = try file.stat(io);

        var buf: [512]u8 = @splat(0);
        var reader = file.reader(io, &buf);

        const width = (try reader.interface.peekDelimiterExclusive('\n')).len;
        const height = stat.size / (width + 1);

        const data = try gpa.alloc(u8, width * height);
        var indices = try gpa.alloc(usize, width * height);

        var offset: usize = 0;
        var idx: usize = 0;
        while (try reader.interface.takeDelimiter('\n')) |line| {
            @memcpy(data[offset .. offset + width], line.ptr);
            for (data[offset .. offset + width], 0..) |v, i| {
                if (v == '#') indices[idx] = offset + i;
                idx += 1;
            }
            offset += width;
        }
        indices = try gpa.realloc(indices, idx);

        return .{
            .allocator = gpa,
            .indices = indices,
            .data = data,
            .width = width,
            .height = height,
        };
    }

    fn deinit(self: Map) void {
        self.allocator.free(self.indices);
        self.allocator.free(self.data);
    }

    fn checkAlignedSquare(self: Map, start: usize, end: usize) !bool {
        if (start >= self.data.len or end >= self.data.len) return error.OOB;
        if (start == end) return false;
        if (self.data[start] != '#') return false;
        if (self.data[end] != '#') return false;
        const width = @mod(end - start, self.width);
        if (self.data[start + width] != '#') return false;
        if (self.data[end - width] != '#') return false;
        const height = (end - start) / self.width;
        if (width != height) return error.NonSquare;
        return true;
    }

    const Square = struct {
        origin: [2]isize,
        u: [2]isize,
        v: [2]isize,
    };

    fn checkSquare(self: Map, square: Square) !bool {
        if (square.u[0] != square.v[1] or square.u[1] != -square.v[0]) return error.NonSquare;
        if (square.u[1] < 0 or square.v[1] < 0) return error.MalformedSquare;
        if (square.origin[0] < 0 or square.origin[1] < 0) return error.OOB;
        if (square.origin[0] + @max(square.u[0], square.v[0]) >= self.width) return error.OOB;
        if (square.origin[0] + @min(square.u[0], square.v[0]) < 0) return error.OOB;
        if (square.origin[1] + square.u[1] + square.v[1] >= self.height) return error.OOB;
        const w: isize = @intCast(self.width);
        const start = square.origin[0] + square.origin[1] * w;
        if (self.data[@intCast(start)] != '#') return false;
        if (self.data[@intCast(start + square.u[0] + square.u[1] * w)] != '#') return false;
        if (self.data[@intCast(start + square.v[0] + square.v[1] * w)] != '#') return false;
        if (self.data[@intCast(start + square.u[0] + square.v[0] + (square.u[1] + square.v[1]) * w)] != '#') return false;
        return true;
    }
};

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const map = Map.init(io, gpa, filename) catch return 0;
    defer map.deinit();
    var count: u64 = 0;
    for (map.indices) |start| {
        const x = @mod(start, map.width);
        if (x == map.width - 1) continue;
        const y: isize = @intCast(start / map.width);
        if (y == map.height - 1) continue;

        var end: usize = start + map.width + 1;
        while (end < map.data.len) : (end += map.width + 1) {
            if (@mod(end, map.width) <= x) break;
            if (map.checkAlignedSquare(start, end) catch |err| switch (err) {
                error.OOB => false,
                else => return 0,
            }) {
                count += 1;
            }
        }
    }
    return count;
}

fn rot(u: [2]isize) [2]isize {
    return .{ -u[1], u[0] };
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const map = Map.init(io, gpa, filename) catch return 0;
    defer map.deinit();
    var count: u64 = 0;
    for (map.indices) |start| {
        const x: isize = @intCast(@mod(start, map.width));
        if (x == map.width - 1) continue;
        const y: isize = @intCast(start / map.width);
        if (y == map.height - 1) continue;

        var dx: isize = 1;
        while (x + dx < map.width) : (dx += 1) {
            var dy: isize = 0;
            while (y + dy < map.height) : (dy += 1) {
                const sq: Map.Square = .{
                    .origin = .{ x, y },
                    .u = .{ dx, dy },
                    .v = rot(.{ dx, dy }),
                };
                const valid = map.checkSquare(sq) catch |err| switch (err) {
                    error.OOB => blk: {
                        break :blk false;
                    },
                    error.NonSquare => return 0,
                    error.MalformedSquare => return 0,
                };
                if (valid) count += 1;
            }
        }
    }
    return count;
}
