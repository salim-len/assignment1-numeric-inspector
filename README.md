# Assignment 1: Numeric Data Inspector

Ok so basically for this assignment I had to write a small program in assembly. It loads some numbers into registers, does simple math with them and saves the answers in memory. Nothing shows up on the screen when it runs, which felt kind of weird at first, but that's how it is. You check the result in the SASM debugger by looking at the registers and memory.

## How I set it up

I used SASM, with NASM as the assembler and 64-bit mode. My file is numeric_inspector.asm.

The program has the usual three parts. In .text I write the instructions. In .data I put numbers that are already there when the program starts. And .bss is just empty space that I reserve with resq, the program fills it later with the results.

global main and main: tell the program where to start. The first line is mov rbp, rsp. I honestly just kept that line because SASM examples always have it at the beginning. After that the real code starts.

Registers are inside the CPU. There are only a few of them but they are fast, and the CPU can only do math with numbers that are in registers. Memory is RAM, it's much bigger but slower. So the whole program is basically this: take a number from memory, put it in a register, do something with it, save the answer back to memory. Over and over.

## The numbers

byte_value is declared with db, so it's 1 byte. Its value is 0x2A, which is 42 in decimal, and in binary it's 00101010. word_value is dw, so 2 bytes, value 0x1234, and in binary that's 0001001000110100. dword_value is dd, 4 bytes, value 0x12345678. And qword_value is dq, 8 bytes, value 0x1122334455667788.

Then there are the numbers for the math. first_number is 125, second_number is 8, and signed_number is -37. 125 in hex is 0x7D by the way.

db, dw, dd and dq really do the same thing, the only difference is the size. 1, 2, 4 or 8 bytes.

There is also MULTIPLIER equ 3. The equ part confused me a little at first. It doesn't take any memory. It's just a name for the number 3 and the assembler puts 3 in the code instead of the name. A variable is different, a variable has a real place in memory and you can change its value while the program runs.

-37 took me a bit to understand too. The computer stores it as 0xFFFFFFFFFFFFFFDB and this is called two's complement. You take 37, that's 00100101, you flip all the bits so it becomes 11011010, then you add 1 and you get 11011011. That's why it ends with DB. All the bytes before that are FF because the number is negative.

### Little-endian

One thing I didn't expect is that big numbers are not stored in memory in the same order as you write them. The smallest byte goes first. For qword_value, which is 0x1122334455667788, the bytes in memory are 88 77 66 55 44 33 22 11. So it's kind of backwards. This is called little-endian.

![Bytes of qword_value in memory](docs/screenshots/06-little-endian.png)

## Loading the numbers

For the byte and the word I used movzx. movzx rax, byte [byte_value] loads the byte into RAX and fills the rest of RAX with zeros, so RAX is just 42 even if there was something else in it before. Same thing for the word, movzx makes RAX equal to 0x1234.

For the doubleword I used mov eax, [dword_value]. I didn't know this at first, but when you write EAX, the top half of RAX also becomes zero, so you still get a clean number, 0x12345678.

For the quadword it's just mov rax, [qword_value]. That loads all 8 bytes at once.

After every load I immediately save the value to memory, into byte_copy, word_copy, dword_copy and qword_copy. I have to do it this way because RAX gets reused for the next load, so if I didn't save it, the old value would just disappear. That was actually my first mistake, I was wondering why all the copies had the same value at the end.

![Loading numbers into registers](docs/screenshots/01-loads.png)

![Values saved in memory](docs/screenshots/02-stores.png)

## The math part

The main numbers are 125 and 8. Before every calculation I load 125 into RAX and 8 into RCX again, because the last calculation leaves its answer in RAX and changes it.

125 + 8 with add gives 133, saved in sum_result. 125 - 8 with sub gives 117, saved in difference_result. 125 x 8 with imul gives 1000, saved in product_result.

![Add, subtract and multiply](docs/screenshots/03-add-sub-mul.png)

Division was the annoying part. Before div I have to do xor edx, edx to make RDX zero. The reason is that div uses RDX and RAX together as the number that gets divided. If RDX still has old junk in it, the answer is completely wrong, and that's exactly what happened to me the first time I tried it. After div rcx, the quotient 15 is in RAX and the remainder 5 is in RDX, so I save both of them separately into quotient_result and remainder_result.

![Division](docs/screenshots/04-division.png)

For the signed one I load -37 into RAX and 8 into RCX and use add again. The answer is -29 and I save it in signed_result. It works because -37 is already stored as those bits, FF...DB plus 8 is FF...E3, and that is -29.

![Signed addition](docs/screenshots/05-signed.png)

My results were: 125 + 8 is 133, 125 - 8 is 117, 125 x 8 is 1000, 125 / 8 is 15 with remainder 5, and -37 + 8 is -29. All of these matched what the assignment said they should be.

## How to run it

You open SASM, you choose NASM and x64 mode in the settings, and then you open the file src/numeric_inspector.asm. Pressing F9 builds and runs the program. Like I said before, nothing will show up on the screen, don't panic, that's normal.

If you want to check the values, press Ctrl+F5 to start the debugger. Turn on the register view and the memory view and just step through the code. When the program finishes, look at sum_result, difference_result, product_result, quotient_result, remainder_result and signed_result in memory. That's where all the answers are.

## Answers to the theory questions

1. Decimal is base 10, people use it, digits 0 to 9. Binary is base 2, only 0 and 1, that's what the computer uses inside. Hex is base 16, digits 0 to 9 and then A to F. Hex is handy because one hex digit is exactly 4 binary digits, so you can write long binary numbers much shorter.

2. 42 in binary is 101010. That's 32 + 8 + 2. And 42 in hex is 0x2A. That's 2 x 16 + 10.

3. A byte is 8 bits, a word is 16 bits, a doubleword is 32 bits and a quadword is 64 bits.

4. Unsigned numbers don't have a sign, all the bits are used for the size, so 8 bits unsigned goes from 0 to 255. Signed numbers use the first bit for the sign, so 8 bits signed goes from -128 to 127.

5. To store a negative number you flip all the bits of the positive number and add 1. For example -37, 37 is 00100101, flipping gives 11011010, adding 1 gives 11011011, so it ends with DB.

6. x86-64 uses little-endian because old Intel processors already did it this way and newer processors kept it so old programs still work. You can see it with qword_value, its bytes in memory are 88 77 66 55 44 33 22 11, smallest byte first.

7. A register is a small and fast place inside the CPU that holds a value for right now. A memory location is one byte in RAM. RAM is way bigger but slower, that's why numbers first get loaded into registers before any math happens.

8. When you load a small value into a 64-bit register with movzx, the value goes into the low bits and everything above it becomes 0. So loading the byte 0x2A makes the whole RAX equal to 0x000000000000002A, no leftover junk.

9. mov copies a value when both sides are the same size. movzx is for when the destination is bigger than the source, it stretches the value and fills the empty bits with 0.

10. RIP always points to the next instruction the CPU is going to run. The CPU runs that instruction and then RIP moves to the following one. The general-purpose registers like RAX, RCX and RDX are where the numbers live while the instructions work with them.

## What I learned

Honestly before this assignment I thought assembly was just writing add and sub and that's it. Turns out most of the program is just moving numbers around. Load, calculate, save, load again. And there are easy ways to mess up, like forgetting to clear RDX before div or forgetting to load the numbers again because RAX already changed.

It's also very different from C++. In C++ the compiler decides everything about registers and sizes for me, I just write 125 + 8. Here I have to write every small step myself. It takes longer and I made more mistakes, but at least now I actually understand what the CPU does when a program runs, instead of just trusting the compiler.
