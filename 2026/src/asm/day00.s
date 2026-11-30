.section	.data

.equ	SYS_READ,	0
.equ	SYS_WRITE,	1
.equ	SYS_OPEN,	2
.equ	SYS_CLOSE,	3
.equ	SYS_FSTAT,	5
.equ	SYS_MMAP,	9
.equ	SYS_EXIT,	60

.equ	STDOUT,	1

.section .text
.globl	asmPartOne
.globl	asmPartTwo

# CALLING CONVENTION:
# RDI, RSI, RDX, RCX, R8, R9 for the first 5 pointer or int arguments
# XMM0-7 for the first 8 floating point arguments
# Additonal arguments are passed on the stack right-to-left (RTL)
#
# Integer return values up to 64 bits are stored in RAX
# Integer return values up to 128 bits are stored in RAX and RDX
#
# RBX, RSP, RBP, R12-R15 must be saved and restored by the callee if used
# All other registers must be saved by the caller if they need to be preserved

# uint64_t asmPartOne(char* filename);
asmPartOne:
	movq	$42,	%rax
	ret

# uint64_t asmPartTwo(char* filename);
asmPartTwo:
	movq	$42,	%rax
	ret
