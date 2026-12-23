#!/bin/bash

zig build iso

qemu-system-x86_64 \
    -m 1G \
    -serial mon:stdio \
    -cdrom image.iso \
    -boot d \
    -action reboot=shutdown,shutdown=pause \
    -d int,cpu_reset,guest_errors \
    -D qemu.log \
    -gdb tcp::1234
