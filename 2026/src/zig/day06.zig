const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Vertex = struct {
    neighbors: [4]?u64 = @splat(null),

    fn degree(self: Vertex) usize {
        var i: usize = 0;
        inline for (&self.neighbors) |n| {
            if (n != null) i += 1;
        }
        return i;
    }
    fn addNeighbor(self: *Vertex, other: usize) void {
        for (self.neighbors, 0..) |n, i| {
            if (n == null) {
                self.neighbors[i] = other;
                break;
            }
        }
    }
    fn removeNeighbor(self: *Vertex, other: usize) void {
        for (self.neighbors, 0..) |n, i| {
            if (n == other) {
                self.neighbors[i] = null;
                break;
            }
        }
    }
};
const Graph = struct {
    count: usize = 0,
    header: [2048]u64 = @splat(0),
    content: [4096]Vertex = @splat(.{}),
    grid: [41][41]u64 = @splat(@splat(0)),

    fn addVertex(self: *Graph, id: u64) void {
        for (self.header) |v| {
            if (v == id) return;
        }
        self.header[self.count] = id;
        self.content[id] = .{ .neighbors = @splat(null) };
        self.count += 1;
    }
    fn removeVertex(self: *Graph, id: u64) void {
        self.count -= 1;
        const idx = blk: for (self.header, 0..) |v, i| {
            if (v == id) break :blk i;
        } else return;
        self.header[idx] = self.header[self.count];
        self.header[self.count] = 0;
    }
    fn assignPositions(self: *Graph, corner: u64, x_dir: usize, gpa: Allocator) !void {
        var placed: std.hash_map.AutoHashMapUnmanaged(u64, void) = .empty;
        defer placed.deinit(gpa);

        var vtx: Vertex = self.content[corner];
        self.grid[0][0] = corner;
        try placed.put(gpa, corner, {});
        var prev = vtx.neighbors[x_dir].?;
        self.grid[0][1] = prev;
        try placed.put(gpa, prev, {});

        for (2..41) |x| {
            prev = self.grid[0][x - 1];
            vtx = self.content[prev];
            for (vtx.neighbors) |n| {
                if (n) |neighbor| {
                    if (placed.contains(neighbor)) continue;
                    const node = self.content[neighbor];
                    if (node.degree() == 4) continue;
                    self.grid[0][x] = neighbor;
                    try placed.put(gpa, neighbor, {});
                    break;
                }
            }
        }

        for (1..41) |y| {
            for (0..41) |x| {
                prev = self.grid[y - 1][x];
                vtx = self.content[prev];
                for (vtx.neighbors) |n| {
                    if (n) |neighbor| {
                        if (placed.contains(neighbor)) continue;
                        self.grid[y][x] = neighbor;
                        try placed.put(gpa, neighbor, {});
                        break;
                    }
                }
            }
        }
    }
    fn findInGrid(self: *const Graph, id: u64) ?[2]usize {
        for (0..41) |y| {
            for (0..41) |x| {
                if (self.grid[y][x] == id) return .{ x, y };
            }
        }
        return null;
    }
};

fn parseInput(io: Io, gpa: Allocator, filename: []const u8) !*Graph {
    const graph = try gpa.create(Graph);
    graph.* = .{};
    errdefer gpa.destroy(graph);

    const file = try Io.Dir.cwd().openFile(io, filename, .{});
    defer file.close(io);

    var buf: [128]u8 = @splat(0);
    var reader = file.reader(io, &buf);

    while (try reader.interface.takeDelimiter('\n')) |line| {
        var iterator = std.mem.splitAny(u8, line, "-,");
        const start: u64 = if (iterator.next()) |id| try std.fmt.parseInt(u64, id, 10) else return error.MalformedInput;
        graph.addVertex(start);
        const vtx: *Vertex = &graph.content[start];
        while (iterator.next()) |id| {
            const other = try std.fmt.parseInt(u64, id, 10);
            graph.addVertex(other);
            const ovtx: *Vertex = &graph.content[other];
            vtx.addNeighbor(other);
            ovtx.addNeighbor(start);
        }
    }

    return graph;
}

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const graph = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return 0;
    };
    defer gpa.destroy(graph);

    var perimiter: std.ArrayList(u64) = .empty;
    defer perimiter.deinit(gpa);
    while (graph.count > 1) {
        for (graph.header) |v| {
            if (v == 0) break;
            const vtx = graph.content[v];
            if (vtx.degree() < 4) {
                perimiter.append(gpa, v) catch |err| {
                    std.log.err("{t}", .{err});
                    return 0;
                };
            }
        }
        for (perimiter.items) |v| {
            const vtx = graph.content[v];
            for (vtx.neighbors) |n| {
                if (n) |neighbor| {
                    graph.content[neighbor].removeNeighbor(v);
                }
            }
            graph.removeVertex(v);
        }
        perimiter.clearRetainingCapacity();
    }

    return graph.header[0];
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) u64 {
    const graph = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return 0;
    };
    defer gpa.destroy(graph);

    var result: u64 = 0;
    const differences: [4]isize = .{ 47 - 29, 47 - 56, 30 - 59, 30 - 35 };
    for (graph.header) |v| blk: {
        if (v == 0) break;
        if (graph.content[v].degree() == 2) {
            for (0..2) |i| {
                graph.assignPositions(v, i, gpa) catch return 0;
                const pos1 = graph.findInGrid(1).?;
                const pos2 = graph.findInGrid(2).?;
                const pos3 = graph.findInGrid(3).?;
                const diffs: [4]isize = .{
                    @as(isize, @intCast(pos1[0])) - @as(isize, @intCast(pos2[0])),
                    @as(isize, @intCast(pos1[0])) - @as(isize, @intCast(pos3[0])),
                    @as(isize, @intCast(pos1[1])) - @as(isize, @intCast(pos2[1])),
                    @as(isize, @intCast(pos1[1])) - @as(isize, @intCast(pos3[1])),
                };
                for (differences, diffs) |d1, d2| {
                    if (d1 != d2) break;
                } else {
                    const pos = graph.findInGrid(2026).?;
                    result = (pos[0] + 47 - pos1[0]) * 100 + (pos[1] + 30 - pos1[1]);
                    break :blk;
                }
            }
        }
    }

    std.log.info("Read result as ({0} / 100),({0} mod 100) = {1},{2}", .{ result, result / 100, result % 100, });
    return result;
}
