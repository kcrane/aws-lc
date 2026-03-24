.text
.file 1 "inserted_by_delocate.c"
.loc 1 1 0
.type BORINGSSL_bcm_text_hash, @object
.size BORINGSSL_bcm_text_hash, 32
BORINGSSL_bcm_text_hash:
.byte 0xae
.byte 0x2c
.byte 0xea
.byte 0x2a
.byte 0xbd
.byte 0xa6
.byte 0xf3
.byte 0xec
.byte 0x97
.byte 0x7f
.byte 0x9b
.byte 0xf6
.byte 0x94
.byte 0x9a
.byte 0xfc
.byte 0x83
.byte 0x68
.byte 0x27
.byte 0xcb
.byte 0xa0
.byte 0xa0
.byte 0x9f
.byte 0x6b
.byte 0x6f
.byte 0xde
.byte 0x52
.byte 0xcd
.byte 0xe2
.byte 0xcd
.byte 0xff
.byte 0x31
.byte 0x80
BORINGSSL_bcm_text_start:
.text
.globl foo
.type foo, @function
.Lfoo_local_target:
foo:
.Ltmp0:

	larl %r5, .L286
	ng %r1, .L287-.L286(%r5)
# WAS brasl %r14, memcpy@PLT
	brasl	%r14, .Lbcm_redirector_memcpy
# WAS lgrl %r1, OPENSSL_cleanse@GOTENT
	lay %r15, -8(%r15)
	stg	%r2, 0(%r15)
	brasl	%r1, .Lbcm_s390x_lgrl_OPENSSL_cleanse_GOTENT
	lgr	%r1, %r2
	lg	%r2, 0(%r15)
	lay %r15, 8(%r15)
# WAS lgrl %r2, free@GOT
	lay %r15, -8(%r15)
	stg	%r1, 0(%r15)
	brasl	%r1, .Lbcm_s390x_lgrl_free_GOT
	lg	%r1, 0(%r15)
	lay %r15, 8(%r15)
# WAS clgrl %r2, free@GOT
	lay %r15, -16(%r15)
	stg	%r1, 0(%r15)
	stg	%r2, 8(%r15)
	brasl	%r1, .Lbcm_s390x_lgrl_free_GOT
	lgr	%r1, %r2
	lg	%r2, 8(%r15)
	clgr	%r2, %r1
	lg	%r1, 0(%r15)
	lay %r15, 16(%r15)
# WAS larl %r3, free@GOT
	lay %r15, -16(%r15)
	stg	%r1, 0(%r15)
	stg	%r2, 8(%r15)
	brasl	%r1, .Lbcm_s390x_larl_free_GOT
	lgr	%r3, %r2
	lg	%r2, 8(%r15)
	lg	%r1, 0(%r15)
	lay %r15, 16(%r15)
# WAS lgrl %r4, bar@GOT
	lay %r15, -16(%r15)
	stg	%r1, 0(%r15)
	stg	%r2, 8(%r15)
	larl	%r1, .Lboringssl_gotent__Lbar_local_target
	lg	%r2, 0(%r1)
	lay	%r4, 0(%r1,%r2)
	lg	%r2, 8(%r15)
	lg	%r1, 0(%r15)
	lay %r15, 16(%r15)
# WAS larl %r5, bar@GOT
	larl	%r5, .Lboringssl_gotent__Lbar_local_target
# WAS lgrl %r0, bar@GOT
	lay %r15, -16(%r15)
	stg	%r1, 0(%r15)
	stg	%r2, 8(%r15)
	larl	%r1, .Lboringssl_gotent__Lbar_local_target
	lg	%r2, 0(%r1)
	lay	%r0, 0(%r1,%r2)
	lg	%r2, 8(%r15)
	lg	%r1, 0(%r15)
	lay %r15, 16(%r15)
# WAS clgrl %r0, bar@GOT
	lay %r15, -16(%r15)
	stg	%r1, 0(%r15)
	stg	%r2, 8(%r15)
	larl	%r1, .Lboringssl_gotent__Lbar_local_target
	lg	%r2, 0(%r1)
	lay	%r1, 0(%r1,%r2)
	clgr	%r0, %r1
	lg	%r2, 8(%r15)
	lg	%r1, 0(%r15)
	lay %r15, 16(%r15)
	br %r14

.globl bar
.type bar, @function
.Lbar_local_target:
bar:
	br %r14

.globl chooser
.type chooser, @function
.Lchooser_local_target:
chooser:
# WAS larl %r2, bar@GOT
	larl	%r2, .Lboringssl_gotent__Lbar_local_target
# WAS lgrl %r1, baz@GOT
	lay %r15, -16(%r15)
	stg	%r2, 0(%r15)
	stg	%r3, 8(%r15)
	larl	%r2, .Lboringssl_gotent__Lbaz_local_target
	lg	%r3, 0(%r2)
	lay	%r1, 0(%r2,%r3)
	lg	%r3, 8(%r15)
	lg	%r2, 0(%r15)
	lay %r15, 16(%r15)
# WAS locge %r1, 0(%r2)
	lay %r15, -8(%r15)
	stg	%r3, 0(%r15)
	lg	%r3, 0(%r2)
	lay	%r3, 0(%r2,%r3)
	locgre	%r1, %r3
	lg	%r3, 0(%r15)
	lay %r15, 8(%r15)
	br %r1

.globl baz
.type baz, @function
.Lbaz_local_target:
baz:
	br %r14

# WAS .section .rodata
.text
.L286:

.L287:

	.quad 0xf000f000f000f000
.text
.loc 1 2 0
BORINGSSL_bcm_text_end:
.balign 2
.type .Lbcm_redirector_memcpy, @function
.Lbcm_redirector_memcpy:
	jg memcpy@PLT
.balign 2
.type .Lbcm_s390x_larl_free_GOT, @function
.Lbcm_s390x_larl_free_GOT:
	larl %r2, free@GOT
	br %r1
.balign 2
.type .Lbcm_s390x_lgrl_OPENSSL_cleanse_GOTENT, @function
.Lbcm_s390x_lgrl_OPENSSL_cleanse_GOTENT:
	lgrl %r2, OPENSSL_cleanse@GOTENT
	br %r1
.balign 2
.type .Lbcm_s390x_lgrl_free_GOT, @function
.Lbcm_s390x_lgrl_free_GOT:
	lgrl %r2, free@GOT
	br %r1
.balign 8
.type .Lboringssl_gotent__Lbar_local_target, @object
.size .Lboringssl_gotent__Lbar_local_target, 8
.Lboringssl_gotent__Lbar_local_target:
	.quad .Lbar_local_target-.Lboringssl_gotent__Lbar_local_target
.balign 8
.type .Lboringssl_gotent__Lbaz_local_target, @object
.size .Lboringssl_gotent__Lbaz_local_target, 8
.Lboringssl_gotent__Lbaz_local_target:
	.quad .Lbaz_local_target-.Lboringssl_gotent__Lbaz_local_target
