.section	.data

.equ	SYS_READ,	0
.equ	SYS_WRITE,	1
.equ	SYS_OPEN,	2
.equ	SYS_CLOSE,	3
.equ	SYS_FSTAT,	5
.equ	SYS_MMAP,	9
.equ	SYS_MUNMAP,	11
.equ	SYS_EXIT,	60

.equ	STDOUT,	1

.section .text
.globl	asmPartOne
.globl	asmPartTwo

.extern	alloc
.extern	printNumber
.extern	parseNumber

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

# struct Entry {
#	count: u16
#	id: u16,
# } (4 bytes)

# void _addEntry(Entry* table, u8 id)
_addEntry:
	pushq	%rbp
	movq	%rsp,	%rbp

	movq	$0,	%rdx

	# while (!(cur.id == 0 || cur.id == id)) {
_addEntry.loop:
	cmpw	$0,	2(%rdi,	%rdx)
	je	_addEntry.loop.after
	cmpw	%si,	2(%rdi,	%rdx)
	je	_addEntry.loop.after
	addq	$4,	%rdx
	jmp	_addEntry.loop
	# }
_addEntry.loop.after:
	movw	%si,	2(%rdi,	%rdx)
	incw	(%rdi, %rdx)

	leave
	ret

# Entry* _fillTable(u8* file, Entry* table)
_fillTable:
	pushq	%rbp
	movq	%rsp,	%rbp
	# u64 count;
	subq	$8,	%rsp
	# Entry* table;
	pushq	%rsi
	# do {
_fillTable.loop:
	# u64 id = parseNumber(file, '\n', &count)
	movq	$0x20,	%rsi
	lea	-8(%rbp),	%rdx
	callq	parseNumber

	# file += count
	addq	-8(%rbp),	%rdi

	# _addEntry(table, id)
	pushq	%rdi
	movq	-16(%rbp),	%rdi
	movq	%rax,	%rsi
	callq	_addEntry
	popq	%rdi

	cmpb	$0,	(%rdi)
	jne	_fillTable.loop
	# } while (*file != 0)

	movq	-16(%rbp),	%rax
	leave
	ret

# u8[3] _findThreeLargest(Entry* table)
_findThreeLargest:
	pushq	%rbp
	movq	%rsp,	%rbp
	# alloc 3 Entry elements on the stack
	subq	$16,	%rsp
	movl	$0,	-8(%rbp)
	movl	$0,	-12(%rbp)
	movl	$0,	-16(%rbp)

	# do {
_findThreeLargest.loop:
	movl	(%rdi),	%eax
	cmpw	-8(%rbp),	%ax
	movl	-8(%rbp),	%edx
	cmovgel	%eax,	%edx
	movl	%edx, -8(%rbp)

	movl	-12(%rbp),	%esi
	cmpw	-12(%rbp),	%ax
	movl	-8(%rbp),	%edx
	cmovgel	%esi,	%edx
	movl	%edx, -8(%rbp)
	movl	-12(%rbp),	%edx
	cmovgel	%eax,	%edx
	movl	%edx, -12(%rbp)

	movl	-16(%rbp),	%esi
	cmpw	-16(%rbp),	%ax
	movl	-12(%rbp),	%edx
	cmovgel	%esi,	%edx
	movl	%edx,	-12(%rbp)
	movl	-16(%rbp),	%edx
	cmovgel	%eax,	%edx
	movl	%edx,	-16(%rbp)

	addq	$4,	%rdi
	cmpw	$0,	2(%rdi)
	jne	_findThreeLargest.loop
	# } while (cur.id != 0)

	nop
	pushq	$0
	movw	-6(%rbp),	%ax
	movw	%ax,	-24(%rbp)
	movw	-10(%rbp),	%ax
	movw	%ax,	-22(%rbp)
	movw	-14(%rbp),	%ax
	movw	%ax,	-20(%rbp)
	movq	-24(%rbp),	%rax

	leave
	ret

# u8[3] _findThreeSmallest(Entry* table)
_findThreeSmallest:
	pushq	%rbp
	movq	%rsp,	%rbp
	# alloc 3 Entry elements on the stack
	subq	$16,	%rsp
	movl	$-1,	-8(%rbp)
	movl	$-1,	-12(%rbp)
	movl	$-1,	-16(%rbp)

	# do {
_findThreeSmallest.loop:
	movl	(%rdi),	%eax
	cmpw	-8(%rbp),	%ax
	movl	-8(%rbp),	%edx
	cmovbel	%eax,	%edx
	movl	%edx, -8(%rbp)

	movl	-12(%rbp),	%esi
	cmpw	-12(%rbp),	%ax
	movl	-8(%rbp),	%edx
	cmovbel	%esi,	%edx
	movl	%edx, -8(%rbp)
	movl	-12(%rbp),	%edx
	cmovbel	%eax,	%edx
	movl	%edx, -12(%rbp)

	movl	-16(%rbp),	%esi
	cmpw	-16(%rbp),	%ax
	movl	-12(%rbp),	%edx
	cmovbel	%esi,	%edx
	movl	%edx,	-12(%rbp)
	movl	-16(%rbp),	%edx
	cmovbel	%eax,	%edx
	movl	%edx,	-16(%rbp)

	addq	$4,	%rdi
	cmpw	$0,	2(%rdi)
	jne	_findThreeSmallest.loop
	# } while (cur.id != 0)

	nop
	pushq	$0
	movw	-6(%rbp),	%ax
	movw	%ax,	-24(%rbp)
	movw	-10(%rbp),	%ax
	movw	%ax,	-22(%rbp)
	movw	-14(%rbp),	%ax
	movw	%ax,	-20(%rbp)
	movq	-24(%rbp),	%rax

	leave
	ret

# Entry* _parseInput(char* filename);
_parseInput:
	pushq	%rbp
	movq	%rsp,	%rbp

	# open
	movq	$SYS_OPEN,	%rax
	movq	$0,	%rsi
	movq	$0,	%rdx
	syscall
	# fstat
	subq	$144,	%rsp
	movq	%rax,	%rdi
	movq	%rsp,	%rsi
	movq	$SYS_FSTAT,	%rax
	syscall
	# mmap
	movq	%rdi,	%r8
	movq	$0,	%rdi
	movq	0x30(%rsp),	%rsi
	movq	$1,	%rdx
	movq	$1,	%r10
	movq	$0,	%r9
	movq	$SYS_MMAP,	%rax
	syscall

	# Entry* table;
	# u8[3] largest; (with padding)
	# u8* file;
	addq	$120,	%rsp
	movq	%rax,	(%rsp)

	# close
	movq	$SYS_CLOSE,	%rax
	movq	%r8,	%rdi
	syscall

	# alloc table (4KiB)
	movq	$4096,	%rdi
	callq	alloc
	addq	$8,	%rax
	movq	%rax,	-8(%rbp)

	# table = _fillTable(file, table)
	movq	(%rsp),	%rdi
	movq	-8(%rbp),	%rsi
	callq	_fillTable

	leave
	ret

# u64 asmPartOne(char* filename);
asmPartOne:
	pushq	%rbp
	movq	%rsp,	%rbp

	callq	_parseInput
	# largest = _findThreeLargest(table)
	movq	%rax,	%rdi
	callq	_findThreeLargest
	movq	%rax,	-16(%rbp)

	movzwq	-16(%rbp),	%rax
	movzwq	-14(%rbp),	%rdx
	mulq	%rdx
	movzwq	-12(%rbp),	%rdx
	mulq	%rdx

	leave
	ret

# u64 asmPartTwo(char* filename);
asmPartTwo:
	pushq	%rbp
	movq	%rsp,	%rbp

	callq	_parseInput
	# largest = _findThreeLargest(table)
	movq	%rax,	%rdi
	callq	_findThreeSmallest
	movq	%rax,	-16(%rbp)

	movzwq	-16(%rbp),	%rax
	movzwq	-14(%rbp),	%rdx
	mulq	%rdx
	movzwq	-12(%rbp),	%rdx
	mulq	%rdx

	leave
	ret
