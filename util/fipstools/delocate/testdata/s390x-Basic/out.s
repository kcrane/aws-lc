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
	lgrl	%r1, .Lboringssl_gotent_OPENSSL_cleanse
	br %r14

# WAS .section .rodata
.text
.L286:

.L287:

	.quad 0xf000f000f000f000
.text
.loc 1 2 0
BORINGSSL_bcm_text_end:
.type .Lbcm_redirector_memcpy, @function
.Lbcm_redirector_memcpy:
	jg memcpy@PLT
.balign 8
.type .Lboringssl_gotent_OPENSSL_cleanse, @object
.size .Lboringssl_gotent_OPENSSL_cleanse, 8
.Lboringssl_gotent_OPENSSL_cleanse:
	.quad OPENSSL_cleanse
