# Assignment 1 - Numeric Data Inspector

ok so this assignment took me longer than i thought it would. basically you write a small assembly program, it loads some numbers into registers, does math with them and saves the answers in memory. nothing shows up on the screen when it runs which is weird but that's just how this one works. you check if it worked by opening the debugger in SASM and looking at registers and memory.

## how i set it up

i used SASM with NASM and 64-bit mode. the file is numeric_inspector.asm.

in the code .text is where the instructions are, .data is where the numbers that already have values live, and .bss is empty space that i reserve with resq and fill later with results. global main and main: just tell it where to start. first line is mov rbp, rsp, i kept that because every SASM example has it and it needs to be there.

registers are inside the cpu. there are only a few of them and they're fast, but the cpu can only do math with numbers that are in registers. memory is ram, it's way bigger but slower. so pretty much the whole program is just: load a number from memory into a register, do something, save it back. that's it, over and over.

## the numbers

byte_value is db so 1 byte, value 0x2A which is 42, in binary 00101010. word_value is dw, 2 bytes, 0x1234, binary is 0001001000110100. dword_value is dd, 4 bytes, 0x12345678. qword_value is dq, 8 bytes, 0x1122334455667788. and the math numbers are first_number 125, second_number 8, signed_number -37. 125 is 0x7D in hex if anyone cares.

db dw dd dq are basically the same instruction, they just change the size. 1, 2, 4, 8 bytes.

MULTIPLIER equ 3 confused me for a bit. equ doesn't reserve any memory, it's just a name for 3 and the assembler swaps the name for the actual number 3 in the code. a variable is different because it lives in memory and its value can change while the program runs.

-37 was another confusing one. the computer keeps it as 0xFFFFFFFFFFFFFFDB. how you get there is you take 37 which is 00100101, flip all the bits to get 11011010, then add 1 so it becomes 11011011. that's why it ends in DB and everything before that is FF, because the first bit being 1 means negative. this is two's complement.

### little-endian

i also didn't expect big numbers to be stored backwards in memory but they are. smallest byte first. so qword_value 0x1122334455667788 sits in memory as 88 77 66 55 44 33 22 11. i checked this myself with the gdb command x/8xb and you can see it in the screenshot, that's where the picture below came from.

![Bytes of qword_value in memory](docs/screenshots/06-little-endian.png)

## loading numbers

for the byte and the word i used movzx. movzx rax, byte [byte_value] puts 42 into rax and fills everything above it with zeros, so rax is clean even if it had junk in it before. same for the word, rax becomes 0x1234.

for the dword i used mov eax, [dword_value]. this one surprised me because writing eax also clears the top half of rax, so you get 0x12345678 with nothing weird above it. for the qword it's just mov rax, [qword_value], loads all 8 bytes.

after each load i save the value into memory right away, byte_copy, word_copy, dword_copy, qword_copy. you have to because rax gets overwritten by the next load. i actually messed this up while taking screenshots, i ran my gdb commands at the very first line before anything executed and got zeros everywhere. took me a minute to realise the stores just hadn't run yet.

![Loading numbers into registers](docs/screenshots/01-loads.png)

![Values saved in memory](docs/screenshots/02-stores.png)

## the math

the main numbers are 125 and 8. i load them again before every calculation because the previous answer is sitting in rax and overwrites it. 125 + 8 with add is 133, saved in sum_result. 125 - 8 with sub is 117, in difference_result. 125 x 8 with imul is 1000, in product_result.

![Add, subtract and multiply](docs/screenshots/03-add-sub-mul.png)

division is where i struggled the most. before div you have to do xor edx, edx to clear rdx. the reason is div doesn't just divide rax, it divides rdx together with rax as one big number. if rdx has garbage in it the answer is nonsense, and i got nonsense the first time because i forgot this line. after div rcx, rax has the quotient 15 and rdx has the remainder 5, so both get saved separately.

![Division](docs/screenshots/04-division.png)

for the signed one i load -37 and 8 and just use add again. result is -29 in signed_result. it works because -37 is already stored as bits, FF...DB plus 8 is FF...E3 and that is -29. same add instruction, no special negative version needed.

![Signed addition](docs/screenshots/05-signed.png)

so in the end i got 133, 117, 1000, 15 remainder 5, and -29. all matched what we were supposed to get.

## how to run it

open SASM, pick NASM and x64 in the settings, open src/numeric_inspector.asm and press F9. the program runs and nothing appears, that's normal, don't worry. if you want to actually check the numbers press Ctrl+F5 for the debugger, turn on registers and memory views, step through it, and at the end look at sum_result, difference_result, product_result, quotient_result, remainder_result and signed_result in memory.

## answers to the questions

1. decimal is base 10 and it's the normal one people use, digits 0 to 9. binary is base 2, only 0 and 1, that's what the computer actually uses. hex is base 16, 0 to 9 and A to F. hex is just a shorter way to write binary because one hex digit is exactly 4 bits.
2. 42 in binary is 101010, that's 32 + 8 + 2. in hex it's 0x2A, that's 2 x 16 + 10.
3. byte is 8 bits, word is 16, doubleword is 32, quadword is 64. each one doubles the previous.
4. unsigned doesn't have a sign, all bits are used for size, so 8 bits unsigned is 0 to 255. signed uses the first bit as a minus sign thing, so 8 bits signed is -128 to 127.
5. you flip all the bits of the positive number and add 1. like -37, 37 is 00100101, flipped is 11011010, +1 is 11011011.
6. x86-64 stayed little-endian because the old intel processors did it that way and everything since kept it compatible. memory shows it clearly, qword_value reads 88 77 66 55 44 33 22 11 in memory, small byte first.
7. a register is a tiny fast spot inside the cpu holding a value right now. a memory location is one byte in ram. ram holds way more but is slower, so numbers get loaded into registers before math.
8. movzx takes a small value, puts it in the low bits of the 64-bit register and zeros everything above. so loading byte 0x2A makes rax completely 0x000000000000002A.
9. mov just copies when both sides are the same size. movzx is when the destination is bigger, it copies and pads the extra bits with zeros.
10. rip is the pointer that always aims at the next instruction. cpu runs that one, rip moves forward, repeat. the general registers rax rcx rdx and others are just where the numbers sit while instructions work on them.

## what i learned

tbh i thought assembly would mostly be writing add and sub. it's not. most of this program was just moving numbers back and forth between memory and registers, loading them again after every step, clearing rdx before div, saving copies before rax gets overwritten. small mistakes like forgetting one line completely change the answer, which happened to me more than once.

also it's nothing like C++. in C++ the compiler handles registers and sizes and i just write 125 + 8 and trust it. here every little step is mine to write. it's slower and easier to mess up, but now those numbers i used to just trust actually make sense to me when i look at registers in the debugger.
