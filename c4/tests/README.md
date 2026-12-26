# pdpmake's test on C4IX

`make test-pdpmake`, from c4's root, runs `test-pdpmake.sh`, at 32 bits
(`c4pc-host --mmu`, `src/c4bb/images`) and at 64 (`c4pc-host64w`,
`.c4pc/disk64`):

1. Upstream's own testsuite (`testsuite/runtest`), copied onto a disk:
   Busybox's ash runs it on C4IX against `/bin/make`, and the host's sh runs
   it against gcc's build of the same sources (`.pdpmake/host/make`).
   C4IX's PASS, FAIL and SKIPPED lines must be the host's, line for line.
2. make with C4IX's own tools: a program built by `cc` from a makefile and
   run; nothing to do a second time; a header touched (file times on
   C4IX's /tmp), so it is built again; `-n`; a failing command's exit
   code and message; `-C`. Its lines must be the ones the script names.

Its files are in `.pdpmake/test`: `out32.txt` and `out64.txt` are C4IX's
whole sessions.
