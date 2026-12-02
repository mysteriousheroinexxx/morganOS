.intel_syntax noprefix

.global _start

_start:
  cli

  mov rax, cr0
  btr rax, 0
  bts rax, 0
  mov cr0, rax

  mov rax, cr4
  btr rax, 9
  bts rax, 9
  btr rax, 10
  bts rax, 10
  mov cr4, rax
  
  and rsp, -16
  
  xor rbp, rbp

  call kmain

.hang:
  cli
  hlt
  jmp .hang

