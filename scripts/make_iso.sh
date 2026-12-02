#!/bin/sh
set -eu

# # Download Limine
# curl -fL -o limine-binary.tar.gz \
#     https://github.com/Limine-Bootloader/Limine/releases/latest/download/limine-binary.tar.gz

# Extract and build
rm -rf limine-binary
tar -xzf limine-binary.tar.gz
make -C limine-binary

# Prepare ISO directory
rm -rf iso_root

mkdir -p iso_root/boot/limine
mkdir -p iso_root/EFI/BOOT

# Copy kernel
cp zig-out/bin/morgan.elf iso_root/boot/

# Copy Limine files
cp limine.conf \
   limine-binary/limine-bios.sys \
   limine-binary/limine-bios-cd.bin \
   limine-binary/limine-uefi-cd.bin \
   iso_root/boot/limine/

# Copy EFI executables
cp limine-binary/BOOTX64.EFI \
   limine-binary/BOOTIA32.EFI \
   iso_root/EFI/BOOT/

# Generate ISO
xorriso -as mkisofs -R -r -J \
    -b boot/limine/limine-bios-cd.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    -hfsplus -apm-block-size 2048 \
    --efi-boot boot/limine/limine-uefi-cd.bin \
    -efi-boot-part --efi-boot-image \
    --protective-msdos-label \
    iso_root -o image.iso

# Install BIOS stages
./limine-binary/limine bios-install image.iso
