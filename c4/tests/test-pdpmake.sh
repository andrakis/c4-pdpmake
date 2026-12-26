#!/bin/bash
# test-pdpmake.sh -- make test-pdpmake, from c4's root: C4IX's /bin/make
# (pdpmake, c4.mk) at 32 bits (c4pc-host --mmu, this tree's images) and at
# 64 (c4pc-host64w, .c4pc/disk64).
#
# 1. upstream's own testsuite (testsuite/runtest, 68 cases): run by ash on
#    C4IX against /bin/make, and by the host's sh against gcc's build of
#    the same sources (.pdpmake/host/make). C4IX's PASS, FAIL and SKIPPED
#    lines must be the host's, line for line.
# 2. make with C4IX's own tools: a program built by cc from a makefile,
#    run; nothing to do the second time; a header touched, so it is built
#    again; -n; a failing command's exit code; make -C. Its lines must be
#    the ones below.
set -u
IMAGES=${PDPMAKE_IMAGES:-src/c4bb/images}
D64=.c4pc/disk64
PM=ports/pdpmake
W=.pdpmake/test
fail=0
if ! command -v mke2fs > /dev/null; then
  echo "  skip  pdpmake (no e2fsprogs)"
  exit 0
fi
rm -rf $W && mkdir -p $W/src $W/host
cp -r $PM/testsuite $W/src/testsuite
mkdir -p $W/src/hello
cat > $W/src/hello/greet.h << 'EOF'
#define GREETING "hello from make"
EOF
cat > $W/src/hello/hello.c << 'EOF'
#include <stdio.h>
#include "greet.h"
int main() { printf("%s\n", GREETING); return 0; }
EOF
printf 'hello.c4r: hello.c greet.h\n\tcc -o hello.c4r hello.c\nfail:\n\t@echo before\n\t@false\n\t@echo after\n.PHONY: fail\n' > $W/src/hello/Makefile
cat > $W/src/t2.sh << 'EOF'
# t2.sh: make with C4IX's tools, in a copy of hello/ in /tmp
cp -r /mnt/a/hello /tmp/pmh && cd /tmp/pmh || exit 1
make > /tmp/pm1 2>&1; echo "make=$?"; grep -c '^cc -o hello.c4r hello.c$' /tmp/pm1
./hello.c4r
make 2>&1; echo "again=$?"
sleep 1; touch greet.h
make -n 2>&1; echo "n=$?"
make > /dev/null 2>&1; echo "touched=$?"; ./hello.c4r
make fail 2>&1; echo "fail=$?"
cd / && make -C /tmp/pmh hello.c4r 2>&1; echo "C=$?"
EOF
cat > $W/want2.txt << 'EOF'
make=0
1
hello from make
make: 'hello.c4r' is up to date
again=0
cc -o hello.c4r hello.c
n=0
touched=0
hello from make
before
make: (Makefile:5): failed to build 'fail' exit 1
fail=2
make: 'hello.c4r' is up to date
C=0
EOF
mke2fs -q -t ext2 -b 1024 -d $W/src $W/disk.img 8M

# the host's answers to the testsuite: gcc's build of the same sources
cp -r $PM/testsuite $W/host/testsuite
cp .pdpmake/host/make $W/host/make
(cd $W/host/testsuite && LC_ALL=C sh ./runtest) > $W/want.txt 2>&1
n=$(grep -c '^PASS' $W/want.txt)

{
  echo 'mount hd0 /mnt/a'
  echo 'mkdir /tmp/pm'
  echo 'cp -r /mnt/a/testsuite /tmp/pm/testsuite'
  echo 'cp /bin/make /tmp/pm/make'
  echo 'echo "== t"'
  echo 'cd /tmp/pm/testsuite && PATH=/usr/busybox/mmu/bin:/usr/busybox/bin:/bin ash ./runtest < /dev/null > /tmp/o 2>&1; cd /'
  echo 'cat /tmp/o'
  echo 'echo "== t2"'
  echo 'PATH=/usr/busybox/mmu/bin:/usr/busybox/bin:/bin ash /mnt/a/t2.sh < /dev/null > /tmp/o2 2>&1'
  echo 'cat /tmp/o2'
  echo 'echo "== end"'
  echo 'exit'
} > $W/in.txt

between () {   # between FROM TO FILE: the lines between the markers, less sh's prompts
  sed -n "/^$1\$/,/^$2\$/p" $3 | sed -e '1d' -e '$d' | grep -v '^[a-z0-9]*@[a-z0-9-]*:[^ ]*[$#] *$'
}
run () {   # run BITS: the session, then its answers against the host's
  local bits=$1 o=$W/out$1.txt
  if [ $bits = 32 ]; then
    timeout 900 ./c4pc-host --mmu -m 64 -d $IMAGES/disk --disk $W/disk.img $IMAGES/c4ix32.c4r < $W/in.txt 2>&1 | tr -d '\r' > $o
  else
    timeout 900 ./c4pc-host64w --mmu -m 128 -d $D64 --disk $W/disk.img $D64/c4ix.c4r < $W/in.txt 2>&1 | tr -d '\r' > $o
  fi
  between '== t' '== t2' $o > $W/got$bits.txt
  between '== t2' '== end' $o > $W/got2-$bits.txt
  if cmp -s $W/want.txt $W/got$bits.txt; then
    echo "  ok    ($bits-bit) testsuite: $n PASS, every line the host's"
  else
    echo "  FAIL  ($bits-bit) testsuite: not the host's lines (<: the host, >: C4IX)"
    diff $W/want.txt $W/got$bits.txt | grep '^[<>]' | head -20
    fail=1
  fi
  if cmp -s $W/want2.txt $W/got2-$bits.txt; then
    echo "  ok    ($bits-bit) make with cc: built, up to date, rebuilt, -n, a failure, -C"
  else
    echo "  FAIL  ($bits-bit) make with cc (<: wanted, >: C4IX)"
    diff $W/want2.txt $W/got2-$bits.txt | grep '^[<>]' | head -20
    fail=1
  fi
}

echo "  ---   pdpmake, C4IX's make"
if ! [ -s $W/want.txt ] || [ "$n" = 0 ]; then
  echo "  FAIL  the host's run of the testsuite passed nothing ($W/want.txt)"; exit 1
fi
if [ -f $IMAGES/c4ix32.c4r ] && [ -f $IMAGES/disk/c4ix-pdpmake.c4r ]; then run 32; else echo "  FAIL  32-bit: no $IMAGES/c4ix32.c4r or c4ix-pdpmake.c4r"; fail=1; fi
if [ -x ./c4pc-host64w ] && [ -f $D64/c4ix.c4r ] && [ -f $D64/c4ix-pdpmake.c4r ]; then run 64; else echo "  FAIL  64-bit: no c4pc-host64w or $D64 with pdpmake"; fail=1; fi
[ $fail = 0 ] || { echo "  (C4IX's sessions: $W/out32.txt, $W/out64.txt)"; exit 1; }
exit 0
