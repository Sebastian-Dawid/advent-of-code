const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const Parameters = struct {
    seed: []const u8,
    start: usize,
    length: usize,
};

fn parseInput(io: Io, gpa: Allocator, filename: []const u8) !Parameters {
    const file = try Io.Dir.cwd().openFile(io, filename, .{});
    defer file.close(io);

    var buf: [128]u8 = @splat(0);
    var reader = file.reader(io, &buf);

    _ = try reader.interface.takeDelimiter(':');
    const seed = if (try reader.interface.takeDelimiter('\n')) |str|
        try gpa.dupe(u8, str[1..])
    else
        return error.MalformedInput;
    errdefer gpa.free(seed);

    _ = try reader.interface.takeDelimiter(':');
    const start = if (try reader.interface.takeDelimiter('\n')) |str|
        try std.fmt.parseInt(usize, str[1..], 10)
    else
        return error.MalformedInput;

    _ = try reader.interface.takeDelimiter(':');
    const length = if (try reader.interface.takeDelimiter('\n')) |str|
        try std.fmt.parseInt(usize, str[1..], 10)
    else
        return error.MalformedInput;

    return .{
        .seed = seed,
        .start = start,
        .length = length,
    };
}

pub fn partOne(io: Io, gpa: Allocator, filename: []const u8) [*c]const u8 {
    const parameters = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return null;
    };
    defer gpa.free(parameters.seed);

    var size = parameters.seed.len;
    var n: usize = 1;
    while (size < parameters.start + parameters.length) : (n += 1) {
        size += n;
    }

    const buffer = gpa.alloc(u8, size) catch |err| {
        std.log.err("{t}", .{err});
        return null;
    };
    defer gpa.free(buffer);
    @memcpy(buffer[0..parameters.seed.len], parameters.seed);

    var i: usize = 1;
    var j: usize = parameters.seed.len;
    while (j < size) : (i += 1) {
        const slice = buffer[i - 1 .. i * 2 - 1];
        const dest = buffer[j .. j + i];
        @memcpy(dest, slice);
        std.mem.reverse(u8, dest);
        j += i;
    }

    const start = parameters.start - 1;
    const end = start + parameters.length;
    return gpa.dupeSentinel(u8, buffer[start..end], 0) catch null;
}

fn findIteration(m: usize, pos: usize) usize {
    const q: f64 = 2 * (@as(f64, @floatFromInt(m)) - @as(f64, @floatFromInt(pos)));
    return @intFromFloat(@ceil(-0.5 + @sqrt(0.25 - q)));
}

pub fn partTwo(io: Io, gpa: Allocator, filename: []const u8) [*c]const u8 {
    const parameters = parseInput(io, gpa, filename) catch |err| {
        std.log.err("{t}", .{err});
        return null;
    };
    defer gpa.free(parameters.seed);

    const buffer = gpa.allocSentinel(u8, parameters.length, 0) catch |err| {
        std.log.err("{t}", .{err});
        return null;
    };

    for (buffer, parameters.start..) |*char, i| {
        var pos = i + 100_000_000_000_000;
        var n: usize = std.math.maxInt(usize);
        while (pos > parameters.seed.len) {
            n = findIteration(parameters.seed.len, pos);
            pos = (2 * n) - (pos - (parameters.seed.len + n * (n - 1) / 2));
        }
        char.* = parameters.seed[pos - 1];
    }

    return buffer;
}
