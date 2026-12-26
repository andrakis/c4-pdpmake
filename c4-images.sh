# c4-images.sh c4ix|c4ix64 -- pdpmake's part of c4's build-images.sh (c4ix)
# and of c4pc's src/c4pc/disk64.sh (c4ix64), which source it from c4's root
# (ports/README.md in c4). make linked against C4IX's libc as
# c4ix-pdpmake.c4r, which c4ix.vfs.txt names /bin/make and /bin/pdpmake.
# Only C4IX has it: the bare machine and C4DOS have no shell for its commands.
case "$1" in
c4ix)
    # make's objects (c4.mk), and the libc kept from the last time C4IX was built
    rm -f $DISK/c4ix-pdpmake.c4r
    if [ -f .pdpmake/main.c4o ] && [ -f $PB/lib/libc.c4s ]; then
        say "linking pdpmake (make) for C4IX"
        ./c4rlink32 .pdpmake/*.c4o -l $PB/lib/libc.c4s -o $DISK/c4ix-pdpmake.c4r > /dev/null
    fi ;;
c4ix64)
    # the 64-bit disk compiles everything again, with lc64 ($LC), JOBS at once
    # (disk64.sh's par)
    say "pdpmake (make), at 64 bits"
    par "-conforming -fno-builtin -c -I src/c4ix/libc/include" pm_ ports/pdpmake \
        check input macro main make modtime rules target utils
    $LINK $T/pm_*.c4o -l $T/lib/libc.c4s -o "$OUT/c4ix-pdpmake.c4r" > /dev/null ;;
esac
