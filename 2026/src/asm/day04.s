.section	.data

.equ	SYS_READ,	0
.equ	SYS_WRITE,	1
.equ	SYS_OPEN,	2
.equ	SYS_CLOSE,	3
.equ	SYS_FSTAT,	5
.equ	SYS_MMAP,	9

.equ	STDOUT,	1

.section .text
.globl	asmPartOne
.globl	asmPartTwo
.extern	alloc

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

# u128 findLength(char* barcode);
_findLength:
	pushq	%rbp
	movq	%rsp,	%rbp


	movq	$0,	%rcx
_findLength.outer:
	subq	$1,	%rsp

	movq	$0,	%rdx
_findLength.copyPattern:
	movb	(%rdi, %rdx),	%al
	movb	%al,	(%rsp, %rdx)
	incq	%rdx
	cmpq	%rcx,	%rdx
	jbe	_findLength.copyPattern

	movq	$0,	%rdx
	movq	%rsp,	%rsi
_findLength.inner:
	cmpq	%rsi,	%rbp
	cmoveq	%rsp,	%rsi
	
	cmpb	$'?',	(%rdi, %rdx)
	je	_findLength.inner.postamble

	cmpb	$'?',	(%rsi)
	je	_findLength.inner.replace

	movb	(%rsi),	%al
	cmpb	%al,	(%rdi, %rdx)
	jne	_findLength.inner.failed

_findLength.inner.replace:
	movb	(%rdi, %rdx),	%al
	movb	%al,	(%rsi)
_findLength.inner.postamble:
	incq	%rsi
	incq	%rdx
	cmpb	$'\n',	(%rdi,	%rdx)
	jne	_findLength.inner
	jmp	_findLength.return
_findLength.inner.failed:
	incq	%rcx
	cmpb	$'\n',	(%rdi, %rcx)	
	jne	_findLength.outer

_findLength.return:
	movq	%rcx,	%rax
	incq	%rax
	incq	%rdx
	leave
	ret

# u64 asmPartOne(char* filename);
asmPartOne:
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

	# u64 count;
	# u8* file;
	addq	$128,	%rsp
	movq	%rax,	(%rsp)

	# close
	movq	$SYS_CLOSE,	%rax
	movq	%r8,	%rdi
	syscall

	movq	(%rsp),	%rdi
asmPartOne.loop:
	callq	_findLength
	addq	%rax,	-8(%rbp)
	addq	%rdx,	%rdi

	cmpb	$0,	(%rdi)
	jne	asmPartOne.loop

	movq	-8(%rbp),	%rax
	leave
	ret

# u64 asmPartTwo(char* filename);
asmPartTwo:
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

	# size_t size;
	# u8* file;
	addq	$128,	%rsp
	movq	%rsi,	-8(%rbp)
	movq	%rax,	(%rsp)

	# close
	movq	$SYS_CLOSE,	%rax
	movq	%r8,	%rdi
	syscall

	movq	-8(%rbp),	%rdi
	callq	alloc

	movq	(%rsp),	%rdi
	movq	%rax,	%rsi
	movq	$0,	%rax
	movq	$0,	%rcx
	movq	$0,	%rdx
asmPartTwo.loop:
	movb	(%rdi, %rcx),	%al
	cmpb	$'\n',	%al
	je	asmPartTwo.loop.postamble
	movb	%al,	(%rsi, %rdx)
	incq	%rdx
asmPartTwo.loop.postamble:
	incq	%rcx
	cmpb	$0,	(%rdi, %rcx)
	jne	asmPartTwo.loop

asmPartTwo.debug:
	nop
	movb	$'\n',	(%rsi, %rdx)

	movq	%rsi,	%rdi
	callq	_findLength

	leave
	ret
