const std = @import("std");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});

    const target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .freestanding,
        .abi = .none,

        // Enabling software float as SIMD is being disabled
        .cpu_features_add = std.Target.x86.featureSet(&.{
            .sse,
            .sse2,
        }),

        .cpu_features_sub = std.Target.x86.featureSet(&.{
            .avx,
            .avx2,
        }),
    });

    const translate = b.addTranslateC(.{
        .root_source_file = b.path("kernel/limine/limine.h"),
        .target = target,
        .optimize = optimize,
        .link_libc = false,
    });

    const kernel = b.addExecutable(.{
        // zig fmt: off
        .name = "morgan.elf",
        .root_module = b.createModule(.{ .root_source_file = b.path("kernel/main.zig"),
        .target = target, 
        .optimize = optimize, 
        .code_model = .kernel, 
        .imports = &.{
            .{ .name = "c", .module = translate.createModule() },
        } }),

        .use_llvm = true,
        .use_lld = true,
    });
    // zig fmt: on

    kernel.setLinkerScript(b.path("kernel/linker.ld"));

    kernel.entry = .{ .symbol_name = "kmain" };

    b.installArtifact(kernel);

    const make_iso = b.addSystemCommand(&.{
        "sh",
        "scripts/make_iso.sh",
    });

    make_iso.step.dependOn(b.getInstallStep());

    const iso_step = b.step("iso", "Build bootable ISO");
    iso_step.dependOn(&make_iso.step);
}
