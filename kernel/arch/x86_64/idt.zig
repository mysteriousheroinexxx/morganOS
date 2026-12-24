const std = @import("std");
const console = @import("console");
const InterruptDescriptor = packed struct(u128) {
    isr_low: u16,
    kernel_cs: u16,
    ist: u3,
    reserved1: u5,
    type_attributes: u8,
    isr_mid: u16,
    isr_high: u32,
    reserved2: u32,
};

const max_idt_desc = 256;

const Idtr = packed struct(u80) {
    size: u16,
    offset: u64,
};

var vectors: [max_idt_desc]bool = @splat(false);

var IDT: [max_idt_desc]InterruptDescriptor = undefined;

extern const isr_stub_table: [32]u64;

extern fn flush_idt(idtr: *const Idtr) callconv(.c) void;

pub fn initIDT() void {
    const idtr = Idtr{
        .size = @sizeOf(@TypeOf(IDT)) - 1,
        .offset = @intFromPtr(&IDT),
    };

    for (0..32) |i| {
        setIDTDescriptors(i, &IDT[i], (isr_stub_table[i]), 0x8E);
    }

    flush_idt(&idtr);
}

fn setIDTDescriptors(vector: usize, id: *InterruptDescriptor, isr: u64, flags: u8) void {
    id.isr_low = @truncate(isr);
    id.kernel_cs = 0x08;
    if (vector == 8) {
        id.ist = 1; // double fault is catched
    } else {
        id.ist = 0;
    }
    id.type_attributes = flags;
    id.isr_mid = @truncate(isr >> 16);
    id.isr_high = @truncate(isr >> 32);
    id.reserved1 = 0;
    id.reserved2 = 0;
}

// TODO(MHXXX): add these too SS:RSP (original RSP) -> RFLAGS -> CS -> RIP
const Registers = packed struct(u1408) {
    rax: u64,
    rbx: u64,
    rcx: u64,
    rdx: u64,
    rsi: u64,
    rdi: u64,
    rbp: u64,
    r15: u64,
    r14: u64,
    r13: u64,
    r12: u64,
    r11: u64,
    r10: u64,
    r9: u64,
    r8: u64,
    exception_no: u64,
    error_no: u64,
    rip: u64,
    cs: u64,
    rflags: u64,
    rsp: u64,
    ss: u64,
};

// zig fmt: off
const errorTable = [_][]const u8{
    "Divide Error",
    "Debug",
    "Non-Maskable Interrupt",
    "Breakpoint",
    "Overflow",
    "BOUND Range Exceeded",
    "Invalid Opcode",
    "Device Not Available",
    "Double Fault",
    "Coprocessor Segment Overrun",
    "Invalid TSS",
    "Segment Not Present",
    "Stack-Segment Fault",
    "General Protection",
    "Page Fault",
    "Reserved",
    "x87 Floating-Point Exception",
    "Alignment Check",
    "Machine Check",
    "SIMD Floating-Point Exception",
    "Virtualization Exception",
    "Control Protection Exception",
    "Reserved",
    "Reserved",
    "Reserved",
    "Reserved",
    "Reserved",
    "Reserved",
    "Hypervisor Injection Exception",
    "VMM Communication Exception (AMD SEV-ES)",
    "Security Exception (AMD SVM)",
    "Reserved"
};

// zig fmt: on
export fn exception_handler(regis: *Registers) callconv(.c) void {
    // if (regis.exception_no == 3) {
    //     console.print("KERNEL PANIC: {s}\n", .{errorTable[regis.exception_no]});
    //     return;
    // }
    if (regis.exception_no < 32) {
        console.print("KERNEL PANIC: {s}\n", .{errorTable[regis.exception_no]});
        inline for (comptime std.meta.fieldNames(Registers)) |name| {
            console.print("{s} = {x}\n", .{ name, @field(regis, name) });
        }
    } else {
        interrupt_handler(regis);
    }
}

fn interrupt_handler(regis: *Registers) void {
    _ = regis;
    //TODO(MHXXX): Handle common interrupt like keyboard and timer
    asm volatile (
        \\.intel_syntax noprefix
        \\cli
        \\hlt
    );
}
