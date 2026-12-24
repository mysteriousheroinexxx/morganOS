const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});

    const target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .freestanding,
        .abi = .none,

        .cpu_features_sub = std.Target.x86.featureSet(&.{
            .avx,
            .avx2,
        }),
    });

    const translate = b.addTranslateC(.{
        .root_source_file = b.path("kernel/c.h"),
        .target = target,
        .optimize = optimize,
        .link_libc = false,
    });

    const c_module = translate.createModule();

    const run_nasm = b.addSystemCommand(&.{
        "nasm",
        "-f",
        "elf64",
    });
    run_nasm.addArg("-o");
    const idt_obj_file = run_nasm.addOutputFileArg2("kernel/arch/x86_64/idt.o", .{});

    run_nasm.addFileArg(b.path("kernel/arch/x86_64/idt.s"));

    const console = b.createModule(.{ .root_source_file = b.path("kernel/lib/console/console.zig"), .target = target, .optimize = optimize, .code_model = .kernel, .red_zone = false, .imports = &.{
        .{ .name = "c", .module = c_module },
    } });

    // zig fmt: off
    const idt = b.createModule(.{
        .root_source_file = b.path("kernel/arch/x86_64/idt.zig"),
        .target = target, 
        .optimize = optimize, 
        .code_model = .kernel, 
        .red_zone = false,
        .imports = &.{
            .{.name = "console", .module = console},
        }
    });

    const main_module = b.createModule(.{
        .root_source_file = b.path("kernel/main.zig"),
        .target = target, 
        .optimize = optimize, 
        .code_model = .kernel, 
        .red_zone = false,
        .imports = &.{
            .{ .name = "c", .module = c_module },
            .{ .name = "idt", .module = idt },
            .{ .name = "console", .module = console},
        },

    });

    const kernel = b.addExecutable(.{
        .name = "morgan.elf",
        .root_module = main_module,
        .use_llvm = true,
        .use_lld = true,
    });
    main_module.addObjectFile(idt_obj_file);
    // zig fmt: on
    kernel.root_module.addAssemblyFile(b.path("kernel/entry.s"));
    kernel.root_module.addAssemblyFile(b.path("kernel/arch/x86_64/gdt.s"));
    kernel.setLinkerScript(b.path("kernel/linker.ld"));

    kernel.entry = .{ .symbol_name = "_start" };

    b.installArtifact(kernel);

    const make_iso = b.addSystemCommand(&.{
        "sh",
        "scripts/make_iso.sh",
    });

    make_iso.step.dependOn(b.getInstallStep());

    const iso_step = b.step("iso", "Build bootable ISO");
    iso_step.dependOn(&make_iso.step);
}
