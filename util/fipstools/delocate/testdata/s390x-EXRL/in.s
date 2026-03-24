.text
.globl foo
.type foo, @function
foo:
	exrl %r3, .Ltmp0
	br %r14
.Ltmp0:
	mvc 0(1,%r4), 0(%r2)
