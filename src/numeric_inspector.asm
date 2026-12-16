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

MULTIPLIER equ 3            ; assembler-time constant (no memory storage):
                            ; every use is replaced by the value 3

section .data
    ; ---- Initialized variables (sizes: db=1B, dw=2B, dd=4B, dq=8B) ----
    byte_value    db 0x2A               ; 1 byte  = 42 decimal
    word_value    dw 0x1234             ; 2 bytes
    dword_value   dd 0x12345678         ; 4 bytes
    qword_value   dq 0x1122334455667788 ; 8 bytes
    first_number  dq 125                ; 8 bytes
    second_number dq 8                  ; 8 bytes
    signed_number dq -37                ; 8 bytes, two's complement:
                                        ; 0xFFFFFFFFFFFFFFDB

section .bss
    ; ---- Copies of loaded values (Part B, Task 2) ----
    ; All stored through 64-bit registers and reserved as resq so the
    ; widened 64-bit values can be inspected uniformly in the debugger.
    byte_copy    resq 1         ; zero-extended copy of byte_value
    word_copy    resq 1         ; zero-extended copy of word_value
    dword_copy   resq 1         ; copy of dword_value
    qword_copy   resq 1         ; copy of qword_value
    first_copy   resq 1         ; copy of first_number
    second_copy  resq 1         ; copy of second_number
    signed_copy  resq 1         ; copy of signed_number

    ; ---- Arithmetic results (Part C), one variable per result ----
    sum_result        resq 1    ; first_number + second_number = 133
    difference_result resq 1    ; first_number - second_number = 117
    product_result    resq 1    ; first_number * second_number = 1000
    quotient_result   resq 1    ; first_number / second_number = 15
    remainder_result  resq 1    ; first_number % second_number = 5
    signed_sum_result resq 1    ; signed_number + second_number = -29
    multiplied_result resq 1    ; first_number * MULTIPLIER (equ) = 375

section .text
    global main
main:
    mov rbp, rsp            ; standard SASM prologue: frame base = stack top

    ; =================================================================
    ; Part B: Data Transfer and Register Operations
    ; Memory -> register -> memory. The register is only a vehicle:
    ; x86 instructions cannot copy memory to memory directly, and
    ; arithmetic operands must be in registers.
    ; =================================================================

    ; ---- Task 1/2: byte and word loaded with MOVZX (zero extension) ----
    ; MOVZX widens the source to the 64-bit destination and fills all
    ; upper bits with 0, so RAX receives exactly 0x2A / 0x1234.
    movzx rax, byte [byte_value]    ; RAX = 0x000000000000002A (42)
    mov [byte_copy], rax

    movzx rax, word [word_value]    ; RAX = 0x0000000000001234
    mov [word_copy], rax

    ; ---- Dword loaded with a 32-bit MOV into EAX ----
    ; Writing EAX in x86-64 also clears bits 63..32 of RAX, so the
    ; 64-bit register ends up holding 0x0000000012345678.
    mov eax, [dword_value]          ; RAX = 0x12345678 (zero-extended)
    mov [dword_copy], rax

    ; ---- Qword and the arithmetic operands loaded with 64-bit MOV ----
    mov rax, [qword_value]          ; RAX = 0x1122334455667788
    mov [qword_copy], rax

    mov rax, [first_number]         ; RAX = 125
    mov [first_copy], rax

    mov rax, [second_number]        ; RAX = 8
    mov [second_copy], rax

    mov rax, [signed_number]        ; RAX = -37 = 0xFFFFFFFFFFFFFFDB
    mov [signed_copy], rax          ; (bit pattern stored unchanged)

after_transfer_checkpoint:          ; CHECKPOINT: inspect RAX and the
                                    ; byte_copy..signed_copy variables

    ; =================================================================
    ; Part C: Basic Arithmetic Operations (125 and 8)
    ; Each operation reloads its operands into registers, computes,
    ; and stores the result in its own .bss variable.
    ; =================================================================

    ; ---- Addition: 125 + 8 = 133 ----
    mov rax, [first_number]
    mov rcx, [second_number]
    add rax, rcx                ; RAX = 133
    mov [sum_result], rax

    ; ---- Subtraction: 125 - 8 = 117 ----
    mov rax, [first_number]
    mov rcx, [second_number]
    sub rax, rcx                ; RAX = 117
    mov [difference_result], rax

    ; ---- Multiplication (signed IMUL): 125 * 8 = 1000 ----
    mov rax, [first_number]
    mov rcx, [second_number]
    imul rax, rcx               ; RAX = 1000
    mov [product_result], rax

    ; ---- Unsigned division: 125 / 8 -> quotient 15, remainder 5 ----
    ; DIV uses a fixed register pair: the 128-bit dividend is RDX:RAX
    ; and the divisor is RCX. RDX must be cleared first, otherwise the
    ; dividend would be the huge leftover RDX:RAX value instead of 125.
    mov rax, [first_number]     ; RAX = 125 (low half of dividend)
    xor edx, edx                ; RDX = 0   (high half of dividend)
    mov rcx, [second_number]    ; RCX = 8   (divisor)
    div rcx                     ; RAX = quotient 15, RDX = remainder 5
after_division_checkpoint:      ; CHECKPOINT: inspect RAX (15) and RDX (5)
    mov [quotient_result], rax
    mov [remainder_result], rdx

    ; ---- Signed addition: -37 + 8 = -29 ----
    ; ADD works on the two's-complement bit patterns directly:
    ; 0xFFFFFFFFFFFFFFDB + 8 = 0xFFFFFFFFFFFFFFE3, i.e. -29 signed.
    mov rax, [signed_number]    ; RAX = -37
    mov rcx, [second_number]    ; RCX = 8
    add rax, rcx                ; RAX = -29
    mov [signed_sum_result], rax

    ; ---- Constant demonstration: MULTIPLIER (equ 3) ----
    ; The assembler substitutes 3 for MULTIPLIER; it owns no memory
    ; and cannot be changed while the program runs.
    mov rax, [first_number]     ; RAX = 125
    imul rax, MULTIPLIER        ; RAX = 125 * 3 = 375
    mov [multiplied_result], rax

after_arithmetic_checkpoint:    ; CHECKPOINT: inspect all result variables

    xor eax, eax                ; return 0 from main
    ret
