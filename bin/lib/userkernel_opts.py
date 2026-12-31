#!/usr/bin/env python3
"""What of Kbuild's commands our front end takes (userkernel.py, usermodule.py)."""
import re, shlex

# how our front end is told to read a unit: what of gcc's options changes the meaning of the text, and no floating point, as Kbuild has it
READ_OPTS = ('-std=gnu11 -funsigned-char -ffreestanding -fms-extensions -fshort-wchar -fno-strict-overflow -fno-common -fno-builtin-wcslen '
             '-fstrict-flex-arrays=3 -ftrivial-auto-var-init=zero -fzero-init-padding-bits=all -mno-sse -mno-mmx -mno-sse2 -mno-3dnow '
             '-mno-avx -mno-sse4a -mno-80387 -mno-fp-ret-in-387')


def opts(comp, src):
    """What of the unit's command says what its text is and means, the directories as they stand on the disk."""
    r, w = [], shlex.split(comp)[1:]
    i = 0
    while i < len(w):
        o = w[i]; i += 1
        if o in ('-include', '-I', '-D', '-U'): o = [o, w[i]]; i += 1
        elif re.match(r'-(?:[DUIO].|fmacro-prefix-map=)', o) or o in ('-nostdinc', '-fPIC'): o = [o]
        else: continue
        r += [x.replace(src, '/src/linux') for x in o]
    return r
