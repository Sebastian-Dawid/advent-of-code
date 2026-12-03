const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Table = struct {
    const Entry = struct { count: u16, id: u16 };
    allocator: Allocator,
    entries: []u16,

    fn deinit(self: Table) void {
        self.allocator.free(self.entries);
    }
    fn findThree(self: Table, comptime smallest: bool) u64 {
        var first: Entry = .{ .id = 0, .count = if (comptime !smallest) 0 else std.math.maxInt(u16) };
        var second: Entry = .{ .id = 0, .count = if (comptime !smallest) 0 else std.math.maxInt(u16) };
        var third: Entry = .{ .id = 0, .count = if (comptime !smallest) 0 else std.math.maxInt(u16) };
        for (self.entries) |id| {
            if (id == 0) break;
            const entry: Entry = .{ .id = id, .count = self.entries[512 + id] };
            if (comptime !smallest) {
                if (first.count <= entry.count) {
                    first = entry;
                } else continue;
                if (second.count <= entry.count) {
                    first = second;
                    second = entry;
                } else continue;
                if (third.count <= entry.count) {
                    second = third;
                    third = entry;
                } else continue;
            } else {
                if (first.count >= entry.count) {
                    first = entry;
                } else continue;
                if (second.count >= entry.count) {
                    first = second;
                    second = entry;
                } else continue;
                if (third.count >= entry.count) {
                    second = third;
                    third = entry;
                } else continue;
            }
        }
        const a: u64 = @intCast(first.id);
        const b: u64 = @intCast(second.id);
        const c: u64 = @intCast(third.id);
        return a * b * c;
    }
};

fn parseInput(io: Io, gpa: Allocator, filename: []const u8) !Table {
    const file = try Io.Dir.cwd().openFile(io, filename, .{});
    defer file.close(io);

    var buf: [16]u8 = @splat(0);
    var reader = file.reader(io, &buf);

    var table: Table = .{
        .allocator = gpa,
        .entries = try gpa.alloc(u16, 4096),
    };
    errdefer table.deinit(); 
    @memset(table.entries, 0);

    var i: usize = 0;
    while (try reader.interface.takeDelimiter('\n')) |line| {
        const id = try std.fmt.parseInt(u16, line, 10);
        if (table.entries[512 + id] == 0) {
            table.entries[i] = id;
            i += 1;
        }
        table.entries[512 + id] += 1;
    }

    return table;
}

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const table = parseInput(io, gpa, filename) catch return 0;
    defer table.deinit();
    return table.findThree(false);
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const table = parseInput(io, gpa, filename) catch return 0;
    defer table.deinit();
    return table.findThree(true);
}
