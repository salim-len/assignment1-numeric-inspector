# Assignment 1: Numeric Data Inspector

## What I had to do

For this assignment I had to write a small NASM program. The program loads numbers from memory into registers, does some math, and saves the answers back in memory. It does not ask for input and it does not print anything. That is normal for this assignment. To check if it works, we open the debugger in SASM and look at the registers and the memory.

## How the program is set up

I used SASM with NASM and x86-64 mode. The file is called `numeric_inspector.asm`.

The program has three parts:

- `.data` has variables that already have values when the program starts.
- `.bss` is empty memory. I reserve space there with `resq` and the program saves results in it later.
- `.text` has the instructions.

`global main` and `main:` mark where the program starts. The first instruction is `mov rbp, rsp`. SASM needs this at the start, so I just kept it.

Registers are inside the CPU. They are fast, but there are only a few of them. Memory is RAM. It is much bigger, but slower. Math is done in registers, not in memory. So my program always does the same thing: load a number from memory into a register, do the math, then save the answer back to memory.

## The numbers

| Variable | Size | Value |
|---|---|---|
| `byte_value` | `db`, 1 byte | `0x2A`, this is 42 |
| `word_value` | `dw`, 2 bytes | `0x1234` |
| `dword_value` | `dd`, 4 bytes | `0x12345678` |
| `qword_value` | `dq`, 8 bytes | `0x1122334455667788` |
| `first_number` | `dq`, 8 bytes | 125 |
| `second_number` | `dq`, 8 bytes | 8 |
| `signed_number` | `dq`, 8 bytes | -37 |

`db`, `dw`, `dd` and `dq` are almost the same. The only difference is the size: 1, 2, 4 or 8 bytes.

There is also `MULTIPLIER equ 3`. This is not a variable. It does not have a place in memory. It is just a name for the number 3, and the assembler replaces the name with 3. A variable is stored in memory and its value can change while the program runs.

42 in binary is `00101010`. `0x1234` in binary is `0001001000110100`. 125 is `0x7D`.

The number -37 is stored as `0xFFFFFFFFFFFFFFDB`. This is called two's complement. To make it, you write 37 in binary, which is `00100101`. Then you flip all the bits, so it becomes `11011010`. Then you add 1, so it becomes `11011011`. That is why the number ends with `DB`. The bytes before it are all `FF` because the number is negative.

### Little-endian

A big number like `qword_value` is not stored in the same order as it is written. The smallest byte goes first. For `0x1122334455667788`, the bytes in memory are:

`88 77 66 55 44 33 22 11`

![Bytes of qword_value in memory](docs/screenshots/06-little-endian.png)

## Loading numbers into registers

I used MOVZX for the byte and for the word:

`movzx rax, byte [byte_value]`

This puts the byte into RAX and fills the rest of RAX with zeros. So RAX is just 42, even if RAX had something else in it before.

`movzx rax, word [word_value]`

This does the same thing with the word. RAX becomes `0x1234`.

For the doubleword I used `mov eax, [dword_value]`. This loads 4 bytes. When EAX is written, the top half of RAX also becomes zero, so RAX is clean `0x12345678`.

For the quadword I used `mov rax, [qword_value]`. This loads all 8 bytes.

After each load I save the value into memory. For example, after the first load I do `mov [byte_copy], rax`. I have to do this because the next load uses RAX again, and the old value would be lost. The copies are called `byte_copy`, `word_copy`, `dword_copy` and `qword_copy`.

![Loading numbers into registers](docs/screenshots/01-loads.png)

![Values saved in memory](docs/screenshots/02-stores.png)

## The math

For each calculation I load 125 into RAX and 8 into RCX. I do this every time because the last calculation changes RAX.

- 125 + 8 with `add` gives 133. It is saved in `sum_result`.
- 125 - 8 with `sub` gives 117. It is saved in `difference_result`.
- 125 x 8 with `imul` gives 1000. It is saved in `product_result`.
- 125 / 8 with `div` gives 15 as the answer and 5 left over. The answer goes into `quotient_result` and the leftover goes into `remainder_result`.

Division took me the longest to understand. Before `div`, I have to clear RDX with `xor edx, edx`. DIV uses RDX and RAX together as the number being divided. If RDX is not cleared, DIV divides the wrong number and the answer is wrong. After `div rcx`, the quotient is in RAX and the remainder is in RDX.

For the signed number, I load -37 into RAX and 8 into RCX, then I use `add` again. The result is -29 and I save it in `signed_result`. ADD works for this because -37 is already stored as bits. `0xFFFFFFFFFFFFFFDB` plus 8 is `0xFFFFFFFFFFFFFFE3`, and that is -29.

| Calculation | Expected result | My result |
|---|---|---|
| 125 + 8 | 133 | 133 |
| 125 - 8 | 117 | 117 |
| 125 x 8 | 1000 | 1000 |
| 125 / 8 | 15, remainder 5 | 15, remainder 5 |
| -37 + 8 | -29 | -29 |

![Add, subtract and multiply](docs/screenshots/03-add-sub-mul.png)

![Division](docs/screenshots/04-division.png)

![Signed addition](docs/screenshots/05-signed.png)

## How to run it

1. Open SASM.
2. Choose NASM as the assembler and x64 as the mode.
3. Open the file `src/numeric_inspector.asm`.
4. Press F9 to build and run it. You will not see any output. This is expected.
5. Press Ctrl+F5 to open the debugger if you want to check the values. Turn on the register view and the memory view, then step through the program. At the end, look at `sum_result`, `difference_result`, `product_result`, `quotient_result`, `remainder_result` and `signed_result` in memory.

## Questions and answers

1. Decimal is base 10 and uses the digits 0 to 9. Binary is base 2 and only uses 0 and 1. Hexadecimal is base 16 and uses 0 to 9 and A to F. One hex digit is the same as 4 binary digits.
2. 42 in binary is `101010`. This is 32 + 8 + 2. 42 in hex is `0x2A`. This is 2 x 16 + 10.
3. A byte has 8 bits. A word has 16 bits. A doubleword has 32 bits. A quadword has 64 bits.
4. In an unsigned number, all bits are used for the size. An 8-bit unsigned number goes from 0 to 255. In a signed number, the first bit is the sign. An 8-bit signed number goes from -128 to 127.
5. A negative number is made by flipping all bits of the positive number and then adding 1. For -37, 37 is `00100101`, flipped it is `11011010`, and plus 1 it is `11011011`.
6. x86-64 uses little-endian because the old Intel processors already used it, and newer processors kept it so old programs still work. For `qword_value`, the bytes in memory are `88 77 66 55 44 33 22 11`, so the smallest byte is first.
7. A register is a small place inside the CPU for holding a value. A memory location is one byte in RAM. Registers are faster, but RAM can hold much more data. This is why numbers are loaded into registers before math.
8. When a small value is loaded into a 64-bit register with MOVZX, the value goes into the low bits and all the bits above it become 0. For example, loading the byte `0x2A` makes RAX equal to `0x000000000000002A`.
9. MOV copies a value when both sides have the same size. MOVZX copies a small value into a bigger register and fills the empty bits with 0.
10. RIP points to the next instruction that the CPU will run. After each instruction, RIP moves to the next one. The general-purpose registers, like RAX, RCX and RDX, hold the numbers that the instructions work with.

## What I learned

I learned that in assembly even simple math has a lot of small steps. Nothing happens by itself. I have to load the numbers, clear RDX before division, and save every answer in the right place. At first I kept forgetting to load the numbers again after each calculation, because RAX changes every time.

Assembly feels very different from C++. In C++ the compiler decides which registers to use and how big the numbers are. In assembly I have to write all of that myself. It is more work and it is easier to make a mistake, but now I understand better what the CPU is actually doing when a program runs.
