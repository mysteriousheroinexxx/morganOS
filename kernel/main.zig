const c = @import("c");
const console = @import("console");
const gdt = @import("arch/x86_64/gdt.zig");
const idt = @import("arch/x86_64/idt.zig");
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
        console.init(framebuffer, 0x00FFF0);
        console.print("{s}", .{"[ MORGAN ]: Good Boy! Framebuffer print works\n"});
    }
    gdt.initGDT();
    idt.initIDT();
    console.print("[ MORGAN ] Before int3.\n", .{});
    asm volatile ("int3");
    console.print("[ MORGAN ] After int3, job as usual.\n", .{});
    console.print("[ MORGAN ] Interrupt system working.\n", .{});
    hcf();
}
