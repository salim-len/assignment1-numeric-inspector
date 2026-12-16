; =====================================================================
; numeric_inspector.asm
; Assignment 1: Assembly Basics, Data Representation, and NASM Syntax
; Architecture : NASM x86-64 (Intel syntax), developed in SASM
; Purpose      : Demonstrate data sizes (db/dw/dd/dq), register/memory
;                data transfer (MOV/MOVZX) and basic arithmetic
;                (ADD/SUB/IMUL/DIV) including a signed operation.
;                No console input/output is required: every result is
;                stored in a .bss variable for debugger inspection.
; =====================================================================

default rel                 ; [label] operands use RIP-relative addressing
                            ; (position-independent x86-64, works in SASM)

section .data
    ; initialized variables and constants are added here

section .bss
    ; uninitialized storage (resq etc.) is added here

section .text
    global main
main:
    mov rbp, rsp            ; standard SASM prologue: frame base = stack top

    ; === NEXT SECTION ===

    xor eax, eax            ; return 0 from main
    ret
