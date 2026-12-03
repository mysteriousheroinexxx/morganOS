const c = @import("c");
const console = @import("lib/console/console.zig");
export var limine_base_revision: [3]u64 align(8) linksection(".limine_requests") = .{
    0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 6,
};

export var framebuffer_request: c.limine_framebuffer_request linksection(".limine_requests") = .{
    .id = .{ 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b, 0x9d5827dcd881dd75, 0xa3148604f6fab11b },
    .revision = 0,
    .response = null,
};

export var limine_requests_start_marker: [4]u64 align(8) linksection(".limine_requests_start") = .{ 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf, 0x785c6ed015d3e316, 0x181e920a7852b9d9 };

export var limine_requests_start_end: [2]u64 align(8) linksection(".limine_requests_end") = .{ 0xadc0e0531bb10d03, 0x9572709f31764c62 };

fn fb_channel(value: u8, mask_size: u8, mask_shift: u8) u32 {
    const size: u6 = @intCast(mask_size);
    const shift: u6 = @intCast(mask_shift);
    const max = (@as(u64, 1) << size) - 1;
    const v: u64 = @intCast(value);
    const scaled = ((v * max) / 255);
    return @intCast(scaled << shift);
}

fn fb_pixel(fb: *c.limine_framebuffer, red: u8, green: u8, blue: u8) u32 {
    return fb_channel(red, fb.red_mask_size, fb.red_mask_shift) | fb_channel(green, fb.green_mask_size, fb.green_mask_shift) | fb_channel(blue, fb.blue_mask_size, fb.blue_mask_shift);
}

fn fb_pattern(fb: *c.limine_framebuffer) void {
    const address = fb.address orelse unreachable;
    const fb_ptr: [*]volatile u32 = @ptrCast(@alignCast(address));
    for (0..fb.height) |y| {
        for (0..fb.width) |x| {
            const nX: u8 = @intCast(x * 255 / fb.width);
            const nY: u8 = @intCast(y * 255 / fb.height);
            fb_ptr[y * (fb.pitch / 4) + x] = fb_pixel(fb, 0, nY, nX);
        }
    }
}

fn hcf() noreturn {
    while (true) {
        asm volatile ("hlt");
    }
}

export fn kmain() callconv(.c) noreturn {
    const base_rev = @as(*const volatile u64, &limine_base_revision[2]).*;
    if (base_rev != 0) {
        hcf();
    }

    const response = @as(*const volatile @TypeOf(framebuffer_request.response), &framebuffer_request.response).*;

    if (response == null) {
        hcf();
    }

    const fb_response = response.*;

    if (fb_response.framebuffer_count == 0) {
        hcf();
    }

    for (0..fb_response.framebuffer_count) |i| {
        const framebuffer: *c.limine_framebuffer = fb_response.framebuffers[i];

        if ((framebuffer.memory_model != 1) or (framebuffer.bpp != 32)) {
            hcf();
        }
        // fb_pattern(framebuffer);
        // console.printChar(framebuffer, 'M', 0x00FFF0);
        // console.printChar(framebuffer, '\n', 0x00FFF0);
        // console.printChar(framebuffer, 'M', 0x00FFF0);
        console.init(framebuffer, 0x00FFF0);
        console.print("{s}", .{"[ MORGAN ]: Good Boy!"});
    }
    hcf();
}
