const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Map = struct {
    allocator: Allocator,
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

        var offset: usize = 0;
        while (try reader.interface.takeDelimiter('\n')) |line| {
            @memcpy(data[offset .. offset + width], line.ptr);
            offset += width;
        }

        return .{
            .allocator = gpa,
            .data = data,
            .width = width,
            .height = height,
        };
    }

    fn deinit(self: Map) void {
        self.allocator.free(self.data);
    }

    fn checkBox(self: Map, start: usize, end: usize) !bool {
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
};

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const map = Map.init(io, gpa, filename) catch return 0;
    defer map.deinit();
    var count: u64 = 0;
    var start: usize = 0;
    while (start < map.data.len - map.width) : (start += 1) {
        const x = @mod(start, map.width);
        var end: usize = start + map.width + 1;
        while (end < map.data.len) : (end += map.width + 1) {
            if (@mod(end, map.width) <= x) break;
            if (map.checkBox(start, end) catch |err| {
                std.log.err("{t}: {} to {}", .{err, start, end});
                return count;
            }) {
                count += 1;
            }
        }
        if (x == map.width - 2) {
            start += 1;
        }
    }
    return count;
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) u64 {
    _ = .{ io, gpa, filename };
    return 42;
}
