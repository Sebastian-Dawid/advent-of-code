const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const PCB = struct {
    const Tile = enum(u4) {
        const Bits = packed struct(u4) {
            up: bool = false,
            right: bool = false,
            down: bool = false,
            left: bool = false,
        };
        blocking = 0b1111,
        vertical = 0b1010,
        horizontal = 0b0101,
        upleft = 0b0110,
        upright = 0b1100,
        downleft = 0b0011,
        downright = 0b1001,
        broken = 0b0000,
        _,

        fn fromBits(bits: Bits) Tile {
            return @fromBackingInt(@backingInt(bits));
        }
        fn toBits(self: Tile) Bits {
            return @fromBackingInt(@backingInt(self));
        }
        fn fromChar(char: u8) !Tile {
            return switch (char) {
                '#' => .blocking,
                '.' => .broken,
                '|' => .vertical,
                '-' => .horizontal,
                'L' => .upright,
                'J' => .upleft,
                'F' => .downright,
                '7' => .downleft,
                else => error.InvalidCharacter,
            };
        }
        fn toChar(self: Tile) u8 {
            return switch (self) {
                .blocking => '#',
                .broken => '.',
                .vertical => '|',
                .horizontal => '-',
                .upright => 'L',
                .upleft => 'J',
                .downright => 'F',
                .downleft => '7',
                _ => '?',
            };
        }
    };

    tiles: []Tile,
    width: usize,
    height: usize,

    fn at(self: PCB, x: usize, y: usize) error{OutOfBounds}!Tile {
        if (x >= self.width or y >= self.height) return error.OutOfBounds;
        return self.tiles[x * self.height + y];
    }

    fn atPtr(self: *PCB, x: usize, y: usize) error{OutOfBounds}!*Tile {
        if (x >= self.width or y >= self.height) return error.OutOfBounds;
        return @ptrCast(self.tiles.ptr + x * self.height + y);
    }

    fn neighborBits(self: PCB, x: usize, y: usize) error{OutOfBounds}!Tile.Bits {
        if (x >= self.width or y >= self.height) return error.OutOfBounds;
        var bits: Tile.Bits = .{};

        bits.left = if (x == 0)
            true
        else
            (self.at(x - 1, y) catch unreachable).toBits().right;

        bits.right = if (x == self.width - 1)
            true
        else
            (self.at(x + 1, y) catch unreachable).toBits().left;

        bits.up = if (y == 0)
            true
        else
            (self.at(x, y - 1) catch unreachable).toBits().down;

        bits.down = if (y == self.height - 1)
            true
        else
            (self.at(x, y + 1) catch unreachable).toBits().up;

        return bits;
    }

    fn timeToPrint(self: PCB) u64 {
        var total: u64 = 0;
        for (0..self.width) |x| {
            for (0..self.height) |y| {
                const t = self.at(x, y) catch unreachable;
                const cost: u64 = switch (t) {
                    .vertical => 2,
                    .horizontal => 3,
                    .downright => 5,
                    .downleft => 7,
                    .upright => 11,
                    .upleft => 13,
                    .broken, .blocking, _ => 0,
                };
                total += cost * (1 + y + 1000 * x);
            }
        }
        return total;
    }

    pub fn format(
        self: @This(),
        writer: *std.Io.Writer,
    ) std.Io.Writer.Error!void {
        try writer.print("PCB:", .{});
        for (0..self.height) |y| {
            try writer.print("\n", .{});
            for (0..self.width) |x| {
                const t = self.at(x, y) catch unreachable;
                try writer.print("{c}", .{t.toChar()});
            }
        }
    }
};

fn parseInput(io: Io, gpa: Allocator, filename: []const u8) !PCB {
    const file = try Io.Dir.cwd().openFile(io, filename, .{});
    defer file.close(io);

    var buf: [1024]u8 = @splat(0);
    var reader = file.reader(io, &buf);

    const first = if (try reader.interface.takeDelimiter('\n')) |f| f else return error.MalformedInput;
    const width = first.len;
    var height: usize = 1;
    while (try reader.interface.takeDelimiter('\n')) |line| {
        if (line.len != width) return error.MalformedInput;
        height += 1;
    }

    const tiles = try gpa.alloc(PCB.Tile, width * height);
    errdefer gpa.free(tiles);
    @memset(tiles, .broken);

    var pcb: PCB = .{
        .tiles = tiles,
        .width = width,
        .height = height,
    };

    try reader.seekTo(0);

    var i: usize = 0;
    while (try reader.interface.takeDelimiter('\n')) |line| {
        for (line, 0..) |c, j| {
            const t = try pcb.atPtr(j, i);
            t.* = try PCB.Tile.fromChar(c);
        }
        i += 1;
    }

    return pcb;
}

fn evalTJunktion(
    t0: PCB.Tile,
    t1: PCB.Tile,
    t2: PCB.Tile,
    r0: PCB.Tile,
    r1: PCB.Tile,
    r2: PCB.Tile,
) ?PCB.Tile {
    if (t0 == .broken and t1 != .broken and t2 != .broken) return r0;
    if (t0 != .broken and t1 == .broken and t2 != .broken) return r1;
    if (t0 != .broken and t1 != .broken and t2 == .broken) return r2;
    return null;
}

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) u64 {
    var pcb = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return 0;
    };
    defer gpa.free(pcb.tiles);

    var changes: usize = std.math.maxInt(usize);
    while (changes != 0) {
        changes = 0;
        for (0..pcb.width) |x| {
            for (0..pcb.height) |y| {
                const tile = pcb.atPtr(x, y) catch unreachable;
                if (tile.* != .broken) continue;

                const n = pcb.neighborBits(x, y) catch unreachable;
                const t = switch (PCB.Tile.fromBits(n)) {
                    .blocking => continue,
                    .broken => blk: {
                        const up = pcb.at(x, y - 1) catch unreachable;
                        const right = pcb.at(x + 1, y) catch unreachable;
                        const down = pcb.at(x, y + 1) catch unreachable;
                        const left = pcb.at(x - 1, y) catch unreachable;
                        const bits: PCB.Tile.Bits = .{
                            .up = up == .broken,
                            .right = right == .broken,
                            .down = down == .broken,
                            .left = left == .broken,
                        };
                        break :blk switch (PCB.Tile.fromBits(bits)) {
                            .blocking, _ => continue,
                            else => |v| v,
                        };
                    },
                    _ => blk0: {
                        const bits: u4 = @backingInt(n);
                        const v = blk1: switch (bits) {
                            0b1000 => { // up, right, down
                                const up = pcb.at(x, y - 1) catch unreachable;
                                const right = pcb.at(x + 1, y) catch unreachable;
                                const down = pcb.at(x, y + 1) catch unreachable;
                                break :blk1 evalTJunktion(up, right, down, .downright, .vertical, .upright);
                            },
                            0b0001 => { // right, down, left
                                const right = pcb.at(x + 1, y) catch unreachable;
                                const down = pcb.at(x, y + 1) catch unreachable;
                                const left = pcb.at(x - 1, y) catch unreachable;
                                break :blk1 evalTJunktion(right, down, left, .downleft, .horizontal, .downright);
                            },
                            0b0010 => { // up, down, left
                                const up = pcb.at(x, y - 1) catch unreachable;
                                const down = pcb.at(x, y + 1) catch unreachable;
                                const left = pcb.at(x - 1, y) catch unreachable;
                                break :blk1 evalTJunktion(up, down, left, .downleft, .upleft, .vertical);
                            },
                            0b0100 => { // up, right, left
                                const up = pcb.at(x, y - 1) catch unreachable;
                                const right = pcb.at(x + 1, y) catch unreachable;
                                const left = pcb.at(x - 1, y) catch unreachable;
                                break :blk1 evalTJunktion(up, right, left, .horizontal, .upleft, .upright);
                            },
                            else => unreachable,
                        };
                        break :blk0 v orelse continue;
                    },
                    else => |v| v,
                };

                tile.* = t;
                changes += 1;
            }
        }
    }

    return pcb.timeToPrint();
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) u64 {
    _ = .{ io, gpa, filename };
    return 42;
}
