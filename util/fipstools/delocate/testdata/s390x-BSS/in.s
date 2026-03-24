.text
.comm foo_storage,8,8
.globl foo
.type foo, @function
foo:
	brasl %r14, foo_storage_bss_get@PLT
	br %r14
