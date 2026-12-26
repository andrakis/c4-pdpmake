# c4.mk -- pdpmake's part of c4's Makefile. c4 includes it from
# ports/pdpmake/c4.mk, its submodule, and runs it from c4's root, with c4's
# tools and variables (ports/README.md in c4). Without it, c4 builds
# everything else, and test-pdpmake says it was skipped.

# make is upstream's units, as they are, compiled by c4lc against C4IX's libc
# and linked with it by c4-images.sh: /bin/make, and /bin/pdpmake by its
# upstream's name. Upstream's defaults: its extensions and POSIX 2024's on
# (make.h), which .POSIX or PDPMAKE_POSIXLY_CORRECT turn off.
PM        := ports/pdpmake
PM_UNITS  := check input macro main make modtime rules target utils
PM_HDRS   := $(PM)/make.h $(wildcard src/c4ix/libc/include/*.h src/c4ix/libc/include/sys/*.h)
PM_CC     := $(call lc32,-c 400000) -O $(IMG_G) -conforming -fno-builtin -c -I src/c4ix/libc/include

.pdpmake/%.c4o: $(PM)/%.c $(PM_HDRS) $(C4LC_LISP) .img_g | $(LC32_BIN)
	@mkdir -p .pdpmake
	$(PM_CC) $< $@ > /dev/null
	@rm -f .pdpmake/$*.pp.c
pdpmake-objs: $(PM_UNITS:%=.pdpmake/%.c4o)
PORT_OBJS += pdpmake-objs
PHONY += pdpmake-objs

# ... and by gcc for the host, the reference test-pdpmake holds C4IX's to:
# 32-bit, as c4 is
.pdpmake/host/make: $(PM_UNITS:%=$(PM)/%.c) $(PM)/make.h
	@mkdir -p .pdpmake/host
	gcc -m32 -O1 -w -o $@ $(PM_UNITS:%=$(PM)/%.c)
pdpmake-host: .pdpmake/host/make
PHONY += pdpmake-host

# c4pc's 64-bit disk (src/c4pc/disk64.sh) compiles the units again
.c4pc/disk64.tar: $(PM_UNITS:%=$(PM)/%.c) $(PM)/make.h

# test-pdpmake: c4/tests/test-pdpmake.sh (c4/tests/README.md): upstream's
# testsuite on C4IX, held to gcc's build's, and make driving C4IX's cc, at
# 32 and 64 bits
test-pdpmake: pdpmake-host c4bb-images c4pc-host c4pc-host64w .c4pc/disk64.tar
	bash $(PM)/c4/tests/test-pdpmake.sh
PORT_TESTS += test-pdpmake
PHONY += test-pdpmake
