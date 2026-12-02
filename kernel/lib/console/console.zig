const c = @import("c");
const std = @import("std");

const font = @import("fonts/font8x16.zig");
var cursor_x: usize = 0;
var cursor_y: usize = 0;
var g_color: u32 = 0xffffff;
var g_framebuffer: *c.limine_framebuffer = undefined;
fn checkAndScroll() void {
    return;
}

fn drawChar(fb: *c.limine_framebuffer, x: usize, y: usize, char: u8, fg: u32) void {
    const glyph = font.font8x16[char];
    const address = fb.address orelse unreachable;
    const fb_ptr: [*]volatile u32 = @ptrCast(@alignCast(address));

    for (0..16) |row| {
        const bits = glyph[row];
        for (0..8) |col| {
            if ((bits & (@as(u8, 0x80) >> @intCast(col))) != 0) {
                fb_ptr[(y + row) * (fb.pitch / 4) + (x + col)] = fg;
            }
        }
    }
}

pub fn printChar(fb: *c.limine_framebuffer, char: u8, fg: u32) void {
    switch (char) {
        '\n' => {
            cursor_x = 0;
            cursor_y += 16;
            checkAndScroll();
        },
        else => {
            drawChar(fb, cursor_x, cursor_y, char, fg);
            cursor_x += 8;
        },
    }
}

pub fn printString(str: []const u8) void {
    for (str) |char| {
        printChar(g_framebuffer, char, g_color);
    }
}

pub fn init(fb: *c.limine_framebuffer, color: u32) void {
    g_framebuffer = fb;
    g_color = color;
}

/// Broken System right now. Use print
fn drain(
    w: *std.Io.Writer,
    data: []const []const u8,
    splat: usize,
) std.Io.Writer.Error!usize {
    if (data.len == 0) return error.WriteFailed;

    var consumed: usize = 0;

    const buffered = w.buffered();

    if (buffered.len != 0) {
        printString(buffered);
        w.end = 0;
    }

    for (data[0 .. data.len - 1]) |bytes| {
        printString(bytes);
        consumed += bytes.len;
    }

    const pattern = data[data.len - 1];

    for (0..splat) |_| {
        printString(pattern);
    }

    consumed += pattern.len * splat;

    return consumed;
}

pub fn writer(buffer: []u8) std.Io.Writer {
    return .{ .buffer = buffer, .end = 0, .vtable = &.{
        .drain = drain,
    } };
}

fn hcf() noreturn {
    while (true) {
        asm volatile ("hlt");
    }
}

pub fn print(comptime fmt: []const u8, args: anytype) void {
    _ = fmt;
    _ = args;

    printString("1. ENTERED\n");

    var buffer: [128]u8 = undefined;

    printString("2. BUFFER CREATED\n");

    const ptr: *volatile u8 = &buffer[0];

    printString("3. BEFORE WRITE\n");

    ptr.* = 0x5A;

    printString("4. AFTER WRITE\n");
}
