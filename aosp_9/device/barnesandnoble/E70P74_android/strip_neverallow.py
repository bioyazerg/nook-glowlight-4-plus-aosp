#!/usr/bin/env python3
import sys

for path in sys.argv[1:]:
    with open(path, 'r') as f:
        text = f.read()
    out, i, n = [], 0, len(text)
    while i < n:
        if text.startswith('(neverallow', i) and (i == 0 or text[i - 1].isspace()):
            depth = 0
            while i < n:
                if text[i] == '(':
                    depth += 1
                elif text[i] == ')':
                    depth -= 1
                    if depth == 0:
                        i += 1
                        break
                i += 1
        else:
            out.append(text[i])
            i += 1
    with open(path, 'w') as f:
        f.write(''.join(out))
