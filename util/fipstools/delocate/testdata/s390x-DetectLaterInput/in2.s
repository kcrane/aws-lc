.text
.globl foo
.type foo, @function
foo:
	brasl %r14, bar@PLT
	br %r14
