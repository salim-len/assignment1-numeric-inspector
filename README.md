# Assignment 1: Numeric Data Inspector

This program loads numbers of different sizes into registers, does simple math with them, and saves every result in memory. There is no input and no output on the screen. To check the program, you open it in the SASM debugger and look at the registers and memory.

## Program structure

The file is `src/numeric_inspector.asm`. I used SASM with NASM and the x86-64 mode.

- `.data` — variables that already have a value when the program starts.
- `.bss` — empty memory (`resq`). The program writes results here.
- `.text` — the instructions.
- `global main` and `main:` — this is where the program starts.

Registers are small and fast places inside the CPU. Memory is bigger and slower. First a value goes from memory into a register, then the math is done in the register, then the answer goes back to memory.

## Data

| Variable | Directive | Size | Value |
|---|---|---|---|
| `byte_value` | `db` | 1 byte (8 bits) | `0x2A` = 42 = `00101010` in binary |
| `word_value` | `dw` | 2 bytes (16 bits) | `0x1234` = `0001001000110100` |
| `dword_value` | `dd` | 4 bytes (32 bits) | `0x12345678` |
| `qword_value` | `dq` | 8 bytes (64 bits) | `0x1122334455667788` |
| `first_number` | `dq` | 8 bytes | 125 = `0x7D` |
| `second_number` | `dq` | 8 bytes | 8 |
| `signed_number` | `dq` | 8 bytes | -37 |

`db`, `dw`, `dd` and `dq` only change the size: 1, 2, 4 or 8 bytes.

A variable has a place in memory and the program can change its value. `MULTIPLIER equ 3` is different. It is just a name for the number 3. The assembler puts 3 in the code instead of the name. It has no address in memory.

The number -37 is stored as `0xFFFFFFFFFFFFFFDB`. This is called two's complement. To get it: write 37 in binary (`00100101`), change all bits (`11011010`), then add 1 (`11011011`). The bytes above it are all `FF` because the number is negative.

### Little-endian

x86-64 saves a big number with the smallest byte first. For `qword_value` (`0x1122334455667788`) the bytes in memory are:

`88 77 66 55 44 33 22 11`

![Bytes in memory](docs/screenshots/06-little-endian.png)

## Loading values

- `movzx rax, byte [byte_value]` loads the byte and puts 42 in RAX. MOVZX fills the rest of RAX with zeros.
- `movzx rax, word [word_value]` does the same for the word. RAX becomes `0x1234`.
- `mov eax, [dword_value]` loads 4 bytes. Writing EAX also clears the top half of RAX, so RAX is `0x12345678`.
- `mov rax, [qword_value]` loads all 8 bytes.

After each load, the value is saved in memory (`byte_copy`, `word_copy`, `dword_copy`, `qword_copy`), because RAX is used again for the next load.

![Loads](docs/screenshots/01-loads.png)

![Saved in memory](docs/screenshots/02-stores.png)

## Math

For every calculation, 125 goes into RAX and 8 goes into RCX. Then:

- `add rax, rcx` → 133
- `sub rax, rcx` → 117
- `imul rax, rcx` → 1000
- `div rcx` → 15 in RAX and 5 in RDX (the remainder)

Before `div`, RDX is cleared with `xor edx, edx`. DIV uses RDX and RAX together as the dividend, so if RDX is not cleared, the program divides the wrong number.

For the signed calculation, -37 goes into RAX and 8 into RCX. `add rax, rcx` gives -29 (`0xFFFFFFFFFFFFFFE3`). ADD works with negative numbers too, because they are stored in two's complement.

| Calculation | Expected | Got |
|---|---|---|
| 125 + 8 | 133 | 133 |
| 125 - 8 | 117 | 117 |
| 125 × 8 | 1000 | 1000 |
| 125 ÷ 8 | 15 remainder 5 | 15 and 5 |
| -37 + 8 | -29 | -29 |

![Add, subtract, multiply](docs/screenshots/03-add-sub-mul.png)

![Division](docs/screenshots/04-division.png)

![Signed addition](docs/screenshots/05-signed.png)

## How to run in SASM

1. Open SASM. Choose NASM as the assembler and x64 mode.
2. Open `src/numeric_inspector.asm`.
3. Press F9 to build and run. Nothing is printed, and that is normal.
4. To check the results, press Ctrl+F5 for the debugger. Turn on the register and memory views and step through the code. After the program finishes, look at the variables in `.bss` (`sum_result`, `product_result`, etc.).

## Answers to the questions

1. Decimal has base 10 (digits 0–9). Binary has base 2 (digits 0 and 1). Hexadecimal has base 16 (0–9 and A–F). One hex digit is exactly 4 binary digits.
2. 42 in binary is `101010` (32 + 8 + 2). 42 in hex is `0x2A` (2×16 + 10).
3. Byte = 8 bits, word = 16 bits, doubleword = 32 bits, quadword = 64 bits.
4. Unsigned numbers have no sign, so all bits are for the size (8 bits: 0 to 255). Signed numbers use the first bit for the sign (8 bits: -128 to 127).
5. A negative number is made by flipping all bits of the positive number and adding 1. For example, -37 ends with byte `0xDB` because 37 is `00100101`, flipped is `11011010`, plus 1 is `11011011`.
6. x86-64 uses little-endian because old Intel processors (starting with the 8086) already did it this way, and new processors stayed compatible. For `qword_value` the memory order is `88 77 66 55 44 33 22 11` — smallest byte first.
7. A register is a small, fast place inside the CPU. A memory location is one byte in RAM. RAM is much bigger but slower, so values are loaded into registers before any math.
8. With MOVZX, the small value goes into the low bits of the 64-bit register and all upper bits become 0. For example, the byte `0x2A` becomes RAX = `0x000000000000002A`.
9. MOV copies a value with the same size on both sides. MOVZX copies a smaller value into a bigger register and fills the extra bits with 0.
10. RIP always points to the next instruction. The CPU runs the instruction at RIP and then moves RIP to the next one. General-purpose registers (RAX, RCX, RDX, …) hold the values that the instructions work with.

## Reflection

I learned that even simple math is many small steps in assembly. To add two numbers, I load them from memory into registers, run ADD, and save the answer back. The division was the hardest part because RDX also takes part in it, and I had to clear RDX first or the answer was wrong.

Assembly is different from C++ because in C++ the compiler does all of this for me. Here I choose the registers, the sizes, and the order of the instructions myself. It takes more work, but now I understand what the CPU really does when a program runs.
