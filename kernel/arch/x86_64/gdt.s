.intel_syntax noprefix

.global gdt_flush

.global reload_segment

.global tss_flush

gdt_flush:
  cli
  lgdt [rdi]
  ret

reload_segment:
  push 0x08
  lea rax, [rip + .reload_cs]
  push rax
  retfq

.reload_cs:
  mov ax, 0x10
  mov ds, ax
  mov ss, ax
  mov es, ax
  mov fs, ax
  mov gs, ax
  ret

tss_flush:
  mov rax, 0x28
  ltr ax
  ret
