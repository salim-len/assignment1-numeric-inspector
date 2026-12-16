# Assignment 1: Assembly Basics, Data Representation, and NASM Syntax

NASM x86-64 program (`src/numeric_inspector.asm`), developed in SASM.

## A. Project Overview

This assignment is an introduction to how an x86-64 processor stores numbers and performs simple calculations when it is programmed directly in assembly language, without a compiler hiding the details.

The purpose of the Numeric Data Inspector is to make the invisible parts of execution visible: how values of different sizes (`db`, `dw`, `dd`, `dq`) sit in memory, how they are widened into 64-bit registers, how a negative number is represented, and how the registers RAX/RCX/RDX are prepared before ADD, SUB, IMUL and DIV.

Summary of the implemented functionality:

- Variables of 1, 2, 4 and 8 bytes in `.data`, plus the assembler constant `MULTIPLIER equ 3`.
- Loads of every variable into registers using `MOVZX` (byte, word), a 32-bit `MOV` (doubleword) and 64-bit `MOV` (qword and the two arithmetic operands).
- Copies of all loaded values stored in separate `.bss` variables through registers.
- Arithmetic on 125 and 8: addition (133), subtraction (117), multiplication (1000), unsigned division (quotient 15, remainder 5).
- One signed operation: −37 + 8 = −29, stored and checked as a 64-bit two's-complement pattern.
- A bonus multiplication by the `equ` constant (125 × 3 = 375) showing how constants differ from variables.

The program needs no keyboard input and prints nothing; correctness is demonstrated by inspecting registers and memory in the debugger, exactly as the assignment requires.

## B. Environment and Program Structure

**Development environment:** SASM IDE, NASM assembler (Intel syntax), x86-64 (64-bit) target mode, Windows. The source file is `src/numeric_inspector.asm`.

**Program sections:**

- `.data` — initialized variables that exist at program start: `byte_value`, `word_value`, `dword_value`, `qword_value`, `first_number`, `second_number`, `signed_number`.
- `.bss` — uninitialized storage reserved with `resq`. The operating system zero-fills it, and the program fills it with register copies and arithmetic results (`byte_copy` … `signed_sum_result`).
- `.text` — the executable instructions.

**Entry point:** `global main` exports the symbol `main` so the linker (invoked by SASM) can find where execution starts, and the label `main:` marks that first instruction. The first instruction, `mov rbp, rsp`, sets up the stack frame base conventionally expected by the SASM/C-runtime startup code; the program ends with `xor eax, eax` (return value 0) followed by `ret`.

**Registers and memory:** memory is a large byte-addressed store holding variables; CPU registers are a small set of fast internal cells (RAX, RCX, RDX, …) that arithmetic instructions actually operate on. The path used throughout this program is *memory → register → memory*: a value is loaded from `.data`, optionally transformed, and stored back into `.bss`. A **register operand** (e.g. `rax`) names such an internal cell, while a **memory operand** (e.g. `[first_number]`) names a location in RAM — `mov rax, [first_number]` is a copy between the two worlds, not a rename.

## C. Data Representation

### C.1 Declared data types and their sizes

| Variable | Directive | Size | Bits | Initial value | Binary / Hex |
|---|---|---|---|---|---|
| `byte_value` | `db` | 1 byte | 8 | 0x2A (= 42) | `00101010` |
| `word_value` | `dw` | 2 bytes | 16 | 0x1234 (= 4660) | `0001001000110100` |
| `dword_value` | `dd` | 4 bytes | 32 | 0x12345678 | `00010010001101000101011001111000` |
| `qword_value` | `dq` | 8 bytes | 64 | 0x1122334455667788 | `0001000100100010001100110100010001010101011001100111011110001000` |
| `first_number` | `dq` | 8 bytes | 64 | 125 | `0x7D` = `01111101` |
| `second_number` | `dq` | 8 bytes | 64 | 8 | `0x08` = `00001000` |
| `signed_number` | `dq` | 8 bytes | 64 | −37 | `0xFFFFFFFFFFFFFFDB` |

The directives differ only in how many bytes they reserve and initialize: `db` defines a byte, `dw` a word (double byte), `dd` a doubleword (4 bytes) and `dq` a quadword (8 bytes). Using the *correct size when accessing* a variable matters just as much: `movzx rax, byte [byte_value]` reads 1 byte, while `mov rax, [qword_value]` reads all 8.

A **variable** (declared with `db`/`dw`/`dd`/`dq` or reserved with `resq`) owns storage at an address and its contents can be changed by the program. A **constant** declared with `MULTIPLIER equ 3` owns no storage at all: the assembler substitutes the text `3` everywhere the name appears (`imul rax, MULTIPLIER` assembles exactly like `imul rax, 3`), it has no address, and it cannot be modified while the program runs. Constants are for readability and single-point-of-change; variables are for data.

### C.2 Signed integers and two's complement

For signed integers the most significant (leftmost) bit is a sign bit: 0 means positive, 1 means negative. Negative numbers use **two's complement**: take the positive value in binary, invert every bit, and add 1. For −37 in 64 bits: 37 is `…00100101`, inverted is `…11011010`, plus 1 gives `…11011011`, and all upper bytes become `FF` because the sign bit is 1 — the full pattern is `0xFFFFFFFFFFFFFFDB`. The useful property is that addition/subtraction hardware needs no special signed mode for +/− mixing at the bit level: `0xFFFFFFFFFFFFFFDB + 8 = 0xFFFFFFFFFFFFFFE3`, which the same ADD instruction correctly interprets as −29.

### C.3 Little-endian representation of `qword_value`

x86-64 stores multi-byte numbers with the **least significant (low) byte at the lowest address** — little-endian order. For `qword_value = 0x1122334455667788` the bytes in memory are:

| Memory offset | Byte stored | Meaning |
|---|---|---|
| `qword_value + 0` | `0x88` | least significant byte |
| `qword_value + 1` | `0x77` | |
| `qword_value + 2` | `0x66` | |
| `qword_value + 3` | `0x55` | |
| `qword_value + 4` | `0x44` | |
| `qword_value + 5` | `0x33` | |
| `qword_value + 6` | `0x22` | |
| `qword_value + 7` | `0x11` | most significant byte |

So the memory sequence reads `88 77 66 55 44 33 22 11` — the reverse of the written number. Loading all eight bytes back with one 64-bit `mov rax, [qword_value]` reassembles `0x1122334455667788`.

![Little-endian layout](docs/screenshots/06-little-endian.png)

## D. Implementation and Results

### D.1 Data transfer instructions

- `movzx rax, byte [byte_value]` and `movzx rax, word [word_value]` — **MOVZX** copies a smaller value into the 64-bit RAX and fills every upper bit with 0 (zero extension), so RAX becomes exactly `0x2A` / `0x1234` regardless of its previous contents. This is the instruction to use for widening *unsigned* byte/word data.
- `mov eax, [dword_value]` — a 32-bit **MOV**. Writing EAX also zeroes bits 63..32 of RAX (x86-64 zero-extension rule), giving RAX = `0x0000000012345678`.
- `mov rax, [qword_value]`, `mov rax, [first_number]`, `mov rax, [second_number]`, `mov rax, [signed_number]` — plain 64-bit MOV loads, no extension needed.
- Every loaded register is immediately stored (`mov [byte_copy], rax`, …) because RAX is reused for the next load; the `.bss` copies are the evidence inspected later.

![Loads into registers](docs/screenshots/01-loads.png)
![Stores in memory](docs/screenshots/02-stores.png)

### D.2 Arithmetic instructions

Each operation reloads 125 into RAX and 8 into RCX, computes, and stores RAX into its own variable:

- `add rax, rcx` → **133** (`sum_result`)
- `sub rax, rcx` → **117** (`difference_result`)
- `imul rax, rcx` → **1000** (`product_result`) — IMUL is the signed multiply; for these positive operands it matches the unsigned result.
- `div rcx` → quotient **15** in RAX (`quotient_result`), remainder **5** in RDX (`remainder_result`). DIV is unsigned and uses a fixed dividend pair RDX:RAX, so `xor edx, edx` clears the high half before dividing — skip that and the CPU would divide a gigantic leftover RDX:RAX value by 8 instead of 125.
- Signed addition `add` on −37 and 8 → **−29** (`signed_sum_result`), the same ADD instruction working on two's-complement patterns.
- `imul rax, MULTIPLIER` → **375** (`multiplied_result`), demonstrating the `equ` constant.

![Addition, subtraction, multiplication](docs/screenshots/03-add-sub-mul.png)
![Division](docs/screenshots/04-division.png)
![Signed addition](docs/screenshots/05-signed.png)

### D.3 Expected vs. actual results

| Operation | Expected | Actual (debugger/memory) |
|---|---|---|
| Load byte/word/dword/qword copies | 0x2A / 0x1234 / 0x12345678 / 0x1122334455667788 | identical in `byte_copy` … `qword_copy` |
| Load first/second/signed copies | 125 / 8 / −37 | identical in `first_copy` / `second_copy` / `signed_copy` |
| Addition 125 + 8 | 133 | 133 (`sum_result`) |
| Subtraction 125 − 8 | 117 | 117 (`difference_result`) |
| Multiplication 125 × 8 | 1000 | 1000 (`product_result`) |
| Unsigned division 125 ÷ 8 | Quotient 15, remainder 5 | RAX = 15, RDX = 5 (`quotient_result`, `remainder_result`) |
| Signed addition −37 + 8 | −29 | −29 = `0xFFFFFFFFFFFFFFE3` (`signed_sum_result`) |
| Constant multiply 125 × MULTIPLIER | 375 | 375 (`multiplied_result`) |

## E. Instructions to Assemble and Run

**Required configuration:** SASM IDE with Assembler = **NASM**, architecture/mode = **x86-64**, Intel syntax. The source file is `src/numeric_inspector.asm`. One line at the top, `default rel`, makes `[label]` operands RIP-relative so the file assembles and links cleanly with current NASM settings.

1. Install SASM.
2. In the settings, select NASM as the assembler and the x64 build mode.
3. Open `src/numeric_inspector.asm` in SASM.
4. Press **F9** to assemble, link and execute. The program produces no console output and returns 0 — that is expected; its results are in memory.
5. To verify, start the debugger (**Ctrl+F5**), open *Show registers* and *Show memory*, set breakpoints after the transfer block, after `div rcx`, and before the final `ret` (the `after_transfer_checkpoint`, `after_division_checkpoint` and `after_arithmetic_checkpoint` labels in the source), and step with F10. Check RAX/RCX/RDX and the `.bss` variables against the table in section D.3, and dump the bytes at `qword_value` to see the little-endian order `88 77 66 55 44 33 22 11`.

Optional command-line equivalent: `nasm -f win64 src/numeric_inspector.asm -o numeric_inspector.o`, then link the object with the usual x86-64 Windows toolchain.

## F. Reflection

This assignment showed me that assembly programming is mostly about managing *where* data lives and *what size* it is: a high-level `125 + 8` becomes loading two quadwords from memory into registers, an ADD, and a store back — and forgetting to clear RDX before DIV silently turns 125 into an astronomically larger dividend. Registers are the processor's fast hands, memory is the warehouse they keep fetching from and returning results to, and instructions like MOVZX exist precisely to bridge the gap between a 1-byte value in memory and a 64-bit register without dragging garbage bits along. Seeing −37 and −29 as `0xFF…DB`/`0xFF…E3` also demystified negative numbers: the hardware never "knows" the sign except by the top bit, and plain addition just works on the patterns.

The main challenge was thinking in fixed sizes and fixed register roles instead of variables with automatic types — DIV especially, with its hard-wired RDX:RAX dividend. That is also the biggest difference from high-level languages: in C++ the compiler chooses registers, widths and calling conventions, and `/` and `%` hide the quotient/remainder split; in assembly every one of those decisions is written out by hand and every mistake (wrong operand size, uncleared RDX) is mine. The payoff is a precise mental model of what the machine actually does, which makes even high-level code much easier to reason about afterwards.

## Data Representation Analysis

1. **Binary, decimal, hexadecimal:** number systems differ in their base — the number of symbols and the weight of each position. Decimal (base 10, digits 0–9) is human-oriented; binary (base 2, digits 0–1) matches hardware switches, so one binary digit is one bit; hexadecimal (base 16, digits 0–9 and A–F) groups exactly four bits per digit, making it a compact way to write binary patterns (one byte = two hex digits).
2. **42 in binary and hex:** 42 = 32 + 8 + 2, so binary `101010` (padded to a byte: `00101010`); 42 = 2·16 + 10, so hexadecimal `0x2A` — which is exactly the `byte_value` used in this program.
3. **Bits per unit:** byte = 8 bits, word = 16 bits, doubleword = 32 bits, quadword = 64 bits (each step doubles the previous size; "word" keeps its historical name from the 16-bit era).
4. **Signed vs. unsigned:** both use the same bit patterns; signed interpretation reserves the top bit as a sign, splitting the range into negatives and positives (e.g. 8-bit signed: −128…127), while unsigned uses all bits for magnitude (8-bit unsigned: 0…255). The *instruction* (ADD vs. ADC-family behaviour, DIV vs. IDIV) and the debugger's signed/hex display decide which reading is intended.
5. **Two's complement:** a negative number is stored as "invert all bits of the positive value and add 1" in the chosen width: −37 → 37 = `…00100101` → inverted `…11011010` → +1 = `…11011011` (`0xDB` in the low byte, `0xFF` in all upper bytes for 64-bit). Adding 1 to a two's-complement number moves it one step toward zero (…FFDB +1 = …FFDC = −36), and −37 + 8 = −29 falls out of ordinary ADD.
6. **Little-endian:** x86-64 inherits little-endian order from the original 8086/8088 design (low byte at the lowest address) and keeps it for compatibility with decades of existing binaries and data formats. It also has a practical benefit: the low-order part of a multi-byte value starts at the same address, so loading just a word or byte of a larger value needs no offset adjustment. Example in this program: `qword_value = 0x1122334455667788` occupies memory as `88 77 66 55 44 33 22 11` (see section C.3).
7. **Register vs. memory location:** a register is a storage cell *inside* the CPU — few in number, extremely fast, and the only place arithmetic instructions can read operands from. A memory location is a byte in RAM (or cache) — vast in number, addressed by a number, slower to reach, and where variables live between instructions. Programs constantly shuttle values between the two (load → compute → store).
8. **MOVZX into a 64-bit register:** the smaller source (e.g. one byte) is copied into the low bits of the destination and **all remaining upper bits are set to 0**. `movzx rax, byte [byte_value]` therefore produces RAX = `0x000000000000002A` no matter what RAX contained before.
9. **MOV vs. MOVZX:** MOV copies between equal-sized operands (register↔register, register↔memory) — and a 32-bit MOV into EAX happens to zero the upper half of RAX as a side effect. MOVZX *widens*: its destination is larger than its source, and the extension bits are filled with zeros, which is what unsigned smaller integers need. (For signed smaller integers the analogous instruction is MOVSX, which replicates the sign bit.)
10. **RIP and general-purpose registers:** RIP (instruction pointer) holds the address of the next instruction; the CPU fetches, decodes and executes the instruction at RIP, then advances RIP by its length (or replaces it on jumps/calls), forming the fetch–decode–execute cycle. General-purpose registers (RAX, RBX, RCX, RDX, RSI, RDI, R8–R15) are the working storage the executed instructions read operands from and write results to — RIP decides *what runs next*, the GPRs decide *what it operates on*.

## Repository structure

```
assignment1-numeric-inspector/
├── src/
│   └── numeric_inspector.asm
├── docs/
│   ├── screenshots/
│   │   ├── 01-loads.png
│   │   ├── 02-stores.png
│   │   ├── 03-add-sub-mul.png
│   │   ├── 04-division.png
│   │   ├── 05-signed.png
│   │   └── 06-little-endian.png
│   └── verification.txt
├── README.md
└── .gitignore
```
