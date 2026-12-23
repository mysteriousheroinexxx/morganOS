const std = @import("std");

const SegmentDescriptor = packed struct(u64) {
    limit_low: u16 = 0xFFFF,
    base_low: u16 = 0,
    base_mid: u8 = 0,
    access_byte: u8,
    limit_high: u4 = 0xF,
    flags: u4,
    base_high: u8 = 0,
};

const Gdtr = packed struct(u80) {
    size: u16,
    offset: u64,
};

// Need null, 2 kernel, 2 user and 2 TSS. 7 descriptors
var GDT: [7]SegmentDescriptor = undefined;

extern fn gdt_flush(gdtr: *const Gdtr) callconv(.c) void;
extern fn reload_segment() callconv(.c) void;
extern fn tss_flush() callconv(.c) void;

pub fn initGDT() void {
    const gdtr = Gdtr{
        .size = @sizeOf(@TypeOf(GDT)) - 1,
        .offset = @intFromPtr(&GDT),
    };
    setGDTEntry(0, 0, 0, 0, 0); // Null descriptor
    setGDTEntry(1, 0x9A, 0xA, 0, 0); // Kernel descriptor
    setGDTEntry(2, 0x92, 0xC, 0, 0); // Kernel descriptor
    setGDTEntry(3, 0xF2, 0xC, 0, 0); // User descriptor
    setGDTEntry(4, 0xFA, 0xA, 0, 0); // User descriptor

    gdt_flush(&gdtr);
    reload_segment();
    setTSSEntry(5);
    tss_flush();
}

fn setGDTEntry(index: u8, access_bytes: u8, flags: u4, base: u64, limit: u64) void {
    GDT[index].access_byte = access_bytes;
    GDT[index].flags = flags;
    GDT[index].limit_low = @truncate(limit);
    GDT[index].limit_high = @truncate(limit >> 16);
    GDT[index].base_low = @truncate(base);
    GDT[index].base_mid = @truncate(base >> 16);
    GDT[index].base_high = @truncate(base >> 24);
}

const Tss = extern struct {
    reserved0: u32 = 0,
    rsp: [3]u64 align(4) = @splat(0),
    reserved1: u64 align(4) = 0,
    ist: [7]u64 align(4) = @splat(0),
    reserved2: u64 align(4) = 0,
    reserved3: u16 = 0,
    iopb: u16 = 104,
};

var tss_entry: Tss = .{};

var kernel_stack: [16384]u8 align(16) = undefined;
var double_fault_stack: [4096]u8 align(16) = undefined;

fn setTSSEntry(idx: u8) void {
    const base: u64 = @intFromPtr(&tss_entry);
    const limit: u64 = @sizeOf(@TypeOf(tss_entry)) - 1;
    setGDTEntry(idx, 0x89, 0x0, base, limit);
    GDT[idx + 1] = @bitCast(base >> 32);
    tss_entry.rsp[0] = @intFromPtr(&kernel_stack) + kernel_stack.len;
    tss_entry.ist[0] = @intFromPtr(&double_fault_stack) + double_fault_stack.len;
}
