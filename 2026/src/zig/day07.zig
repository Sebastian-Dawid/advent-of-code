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
    fn eql(self: Description, other: Description) bool {
        if (std.meta.activeTag(self) != std.meta.activeTag(other)) return false;
        return switch (self) {
            .at => |at| std.mem.eql(isize, &at, &other.at),
            .from => |from| from.origin == other.from.origin and std.mem.eql(isize, &from.offset, &other.from.offset),
            .between => |between| (between.first == other.between.first and between.second == other.between.second) or
                (between.first == other.between.second and between.second == other.between.first),
        };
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

const Definition = std.ArrayList(Description);
const KeyMap = std.hash_map.AutoHashMapUnmanaged(u64, u64);
const Map = std.hash_map.AutoHashMapUnmanaged(u64, Definition);
fn deinitMap(map: *Map, allocator: Allocator) void {
    var iter = map.valueIterator();
    while (iter.next()) |v| {
        v.deinit(allocator);
    }
    map.deinit(allocator);
}
const Cache = std.hash_map.AutoHashMapUnmanaged(Location, [2]isize);

fn resolvePosition(location: Location, map: Map, cache: ?Cache) ![2]isize {
    if (cache) |c| {
        if (c.get(location)) |pos| return pos;
    }
    const descs = map.get(location) orelse return error.LocationDoesNotExist;
    return blk: for (descs.items) |desc| switch (desc) {
        .at => |at| break :blk at,
        .from => |from| {
            const pos: @Vector(2, isize) = try resolvePosition(from.origin, map, cache);
            break :blk pos + @as(@Vector(2, isize), from.offset);
        },
        .between => |between| {
            const pos1: @Vector(2, isize) = try resolvePosition(between.first, map, cache);
            const pos2: @Vector(2, isize) = try resolvePosition(between.second, map, cache);
            break :blk pos1 + (pos2 - pos1) / @as(@Vector(2, isize), .{ 2, 2 });
        },
    } else error.CouldNotResolve;
}

fn parseInput(io: Io, gpa: Allocator, filename: []const u8) !Map {
    const file = try Io.Dir.cwd().openFile(io, filename, .{});
    defer file.close(io);

    var buf: [128]u8 = @splat(0);
    var reader = file.reader(io, &buf);

    var map: Map = .empty;
    errdefer deinitMap(&map, gpa);
    while (try reader.interface.takeDelimiter('\n')) |line| {
        const loc, const desc = try Description.parse(line);
        const result = try map.getOrPut(gpa, loc);
        if (!result.found_existing) {
            result.value_ptr.* = .empty;
        }
        try result.value_ptr.append(gpa, desc);
    }
    return map;
}

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) [2]u64 {
    var map = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return @splat(std.math.maxInt(u64));
    };
    defer deinitMap(&map, gpa);
    const pos = resolvePosition(locationFromName("SHOVEL"), map, null) catch |err| {
        std.log.err("{t}", .{err});
        return @splat(std.math.maxInt(u64));
    };

    return @as([2]u64, .{ @intCast(pos[0]), @intCast(pos[1]) });
}

fn Set(T: type) type {
    return std.hash_map.AutoHashMapUnmanaged(T, void);
}

fn allIdentifiers(map: Map, gpa: Allocator) !Set(Location) {
    var identifiers: Set(Location) = .empty;
    errdefer identifiers.deinit(gpa);
    var iter = map.keyIterator();
    while (iter.next()) |k| {
        const key = k.*;
        try identifiers.put(gpa, key, {});
        const descs = map.get(key) orelse unreachable;
        for (descs.items) |desc| {
            switch (desc) {
                .at => {},
                .from => |f| try identifiers.put(gpa, f.origin, {}),
                .between => |b| {
                    try identifiers.put(gpa, b.first, {});
                    try identifiers.put(gpa, b.second, {});
                },
            }
        }
    }
    return identifiers;
}

fn mergeDuplicateLocations(map: *Map, gpa: Allocator) !KeyMap {
    var kmap: KeyMap = .empty;
    errdefer kmap.deinit(gpa);

    var keys: std.ArrayList(u64) = .empty;
    defer keys.deinit(gpa);
    var kiter = map.keyIterator();
    while (kiter.next()) |k| {
        try keys.append(gpa, k.*);
    }

    for (keys.items) |key| {
        if (!map.contains(key)) continue;

        try kmap.put(gpa, key, key);
        const def0 = map.getPtr(key) orelse unreachable;
        for (keys.items) |other| {
            if (!map.contains(other) or other == key) continue;

            const def1 = map.getPtr(other) orelse unreachable;
            var remove = false;
            for (def0.items) |d0| blk: {
                for (def1.items) |d1| {
                    if (d0.eql(d1)) {
                        remove = true;
                        break :blk;
                    }
                }
            }
            if (remove) {
                try kmap.put(gpa, other, key);
                try def0.appendSlice(gpa, def1.items);
                def1.deinit(gpa);
                _ = map.remove(other);
            }
        }
    }

    return kmap;
}

fn updateIdentifiers(map: *Map, kmap: *KeyMap) void {
    var viter = map.valueIterator();
    while (viter.next()) |def| {
        for (def.items) |*desc| {
            switch (desc.*) {
                .at => {},
                .from => {
                    if (kmap.get(desc.from.origin)) |new| desc.from.origin = new;
                },
                .between => {
                    if (kmap.get(desc.between.first)) |new| desc.between.first = new;
                    if (kmap.get(desc.between.second)) |new| desc.between.second = new;
                },
            }
        }
    }
}

fn deduplicateDefinitions(map: *Map) void {
    var viter = map.valueIterator();
    while (viter.next()) |def| {
        var i: usize = 0;
        while (i < def.items.len) : (i += 1) {
            var j: usize = i + 1;
            while (j < def.items.len) {
                if (def.items[i].eql(def.items[j])) {
                    _ = def.swapRemove(j);
                } else j += 1;
            }
        }
    }
}

const System = struct {
    mapping: std.hash_map.AutoHashMapUnmanaged(Location, usize),
    rows: usize,
    A: []f64,

    fn rowEchelon(self: *System) !void {
        const cols = self.A.len / self.rows;
        const rows = self.rows;

        var h: usize = 0;
        var k: usize = 0;
        while (h < rows and k < cols - 1) {
            const imax: usize = blk: {
                var max = @abs(self.A[k * rows + h]);
                var idx = h;
                for (self.A[k * rows + h + 1 .. (k + 1) * rows], h + 1..) |v, i| {
                    if (@abs(v) > max) {
                        idx = i;
                        max = @abs(v);
                    }
                }
                break :blk idx;
            };
            if (self.A[k * rows + imax] != 0) {
                if (h != imax) {
                    for (k..cols) |j| {
                        std.mem.swap(f64, @ptrCast(self.A.ptr + j * rows + imax), @ptrCast(self.A.ptr + j * rows + h));
                    }
                }
                for (h + 1..rows) |i| {
                    if (self.A[k * rows + i] == 0) continue;
                    const f = self.A[k * rows + i] / self.A[k * rows + h];
                    self.A[k * rows + i] = 0;
                    for (k + 1..cols) |j| {
                        self.A[j * rows + i] -= self.A[j * rows + h] * f;
                    }
                }
                h += 1;
            }
            k += 1;
        }
    }
};

fn buildSystem(map: Map, gpa: Allocator) !System {
    var mapping: std.hash_map.AutoHashMapUnmanaged(Location, usize) = .empty;
    errdefer mapping.deinit(gpa);

    const rows = blk: {
        var total: usize = 0;
        var it = map.valueIterator();
        while (it.next()) |v| total += v.items.len;
        break :blk total * 2;
    };
    const cols = blk: {
        var ids = try allIdentifiers(map, gpa);
        defer ids.deinit(gpa);
        break :blk ids.count() * 2 + 1;
    };
    const A = try gpa.alloc(f64, rows * cols);
    errdefer gpa.free(A);
    @memset(A, 0);

    try mapping.put(gpa, locationFromName("X"), cols - 3);

    var next_col: usize = 0;
    var current_row: usize = 0;
    var it = map.iterator();
    while (it.next()) |kv| {
        const col_a = try mapping.getOrPut(gpa, kv.key_ptr.*);
        if (!col_a.found_existing) {
            col_a.value_ptr.* = next_col;
            next_col += 2;
        }
        const aidx = col_a.value_ptr.*;

        for (kv.value_ptr.items) |desc| {
            switch (desc) {
                .at => |at| {
                    A[rows * (aidx + 0) + current_row + 0] = 1;
                    A[rows * (aidx + 1) + current_row + 1] = 1;

                    A[rows * (cols - 1) + current_row + 0] = @floatFromInt(at[0]);
                    A[rows * (cols - 1) + current_row + 1] = @floatFromInt(at[1]);
                },
                .from => |from| {
                    const col_b = try mapping.getOrPut(gpa, from.origin);
                    if (!col_b.found_existing) {
                        col_b.value_ptr.* = next_col;
                        next_col += 2;
                    }
                    const bidx = col_b.value_ptr.*;

                    A[rows * (aidx + 0) + current_row + 0] = 1;
                    A[rows * (aidx + 1) + current_row + 1] = 1;
                    A[rows * (bidx + 0) + current_row + 0] = -1;
                    A[rows * (bidx + 1) + current_row + 1] = -1;

                    A[rows * (cols - 1) + current_row + 0] = @floatFromInt(from.offset[0]);
                    A[rows * (cols - 1) + current_row + 1] = @floatFromInt(from.offset[1]);
                },
                .between => |between| {
                    const col_b = try mapping.getOrPut(gpa, between.first);
                    if (!col_b.found_existing) {
                        col_b.value_ptr.* = next_col;
                        next_col += 2;
                    }
                    const bidx = col_b.value_ptr.*;

                    const col_c = try mapping.getOrPut(gpa, between.second);
                    if (!col_c.found_existing) {
                        col_c.value_ptr.* = next_col;
                        next_col += 2;
                    }
                    const cidx = col_c.value_ptr.*;

                    A[rows * (aidx + 0) + current_row + 0] = 2;
                    A[rows * (aidx + 1) + current_row + 1] = 2;
                    A[rows * (bidx + 0) + current_row + 0] = -1;
                    A[rows * (bidx + 1) + current_row + 1] = -1;
                    A[rows * (cidx + 0) + current_row + 0] = -1;
                    A[rows * (cidx + 1) + current_row + 1] = -1;
                },
            }
            current_row += 2;
        }
    }

    return .{
        .mapping = mapping,
        .rows = rows,
        .A = A,
    };
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) [2]u64 {
    var map = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return @splat(std.math.maxInt(u64));
    };
    defer deinitMap(&map, gpa);

    var kmap = mergeDuplicateLocations(&map, gpa) catch |err| {
        std.log.err("{t}", .{err});
        return @splat(std.math.maxInt(u64));
    };
    defer kmap.deinit(gpa);
    updateIdentifiers(&map, &kmap);
    deduplicateDefinitions(&map);

    var system = buildSystem(map, gpa) catch |err| {
        std.log.err("{t}", .{err});
        return @splat(std.math.maxInt(u64));
    };
    defer {
        gpa.free(system.A);
        system.mapping.deinit(gpa);
    }
    system.rowEchelon() catch |err| {
        std.log.err("{t}", .{err});
        return @splat(std.math.maxInt(u64));
    };

    const cols = system.A.len / system.rows;
    const x1: u64 = @intFromFloat(system.A[cols * system.rows - 2] / system.A[(cols - 2) * system.rows - 2]);
    const x2: u64 = @intFromFloat(system.A[cols * system.rows - 1] / system.A[(cols - 1) * system.rows - 1]);

    return .{ x1, x2 };
}
