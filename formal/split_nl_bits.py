#!/usr/bin/env python3
"""Turn gate-netlist escaped bits \\name[i] into a real vector \\name [i].

Yosys names an RTL vector bit "name [i]" (space before the index). The
post-route netlist writes each bit as an escaped wire "\\name[i]", so
equiv_make never pairs the state. This rewrite makes those names match.
"""
import re
import sys
from collections import defaultdict

bit_re = re.compile(r"\\([A-Za-z_][A-Za-z0-9_.$]*)\[(\d+)\]")
decl_re = re.compile(r"^[ \t]*wire[ \t]+\\([^ \t]+)[ \t]+\[(\d+)\][ \t]*;[ \t]*$", re.M)


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    no_tie = "--no-tie" in sys.argv
    src, dst = args[0], args[1]
    text = open(src, encoding="utf-8").read()
    found = defaultdict(set)
    for match in bit_re.finditer(text):
        found[match.group(1)].add(int(match.group(2)))
    groups = {}
    holes = []
    for name, bits in sorted(found.items()):
        missing = [i for i in range(max(bits) + 1) if i not in bits]
        if missing and no_tie:
            continue
        groups[name] = bits
        if missing and not no_tie:
            holes.append((name, missing))

    def repl(match: re.Match) -> str:
        name = match.group(1)
        if name not in groups:
            return match.group(0)
        return f"\\{name} [{match.group(2)}]"

    text = bit_re.sub(repl, text)

    def emit(match: re.Match) -> str:
        name = match.group(1)
        bit = int(match.group(2))
        lo = min(groups[name])
        if bit != lo:
            return ""
        hi = max(groups[name])
        return f" wire [{hi}:0] \\{name} ;"

    text = decl_re.sub(emit, text)
    ties = []
    for name, missing in holes:
        for bit in missing:
            # Bits the router deleted are constant 0 in this netlist
            # (unused low bits, see dpd_s12 _unused). Tie them so the
            # vector width matches the RTL and induction can see them.
            ties.append(f" assign \\{name} [{bit}] = 1'b0;")
    if ties:
        text = text.replace("\n  gf180mcu", "\n" + "\n".join(ties) + "\n  gf180mcu", 1)
    text = re.sub(r"\n{3,}", "\n\n", text)
    open(dst, "w", encoding="utf-8", newline="\n").write(text)
    print(f"vectors {len(groups)} holed {len(holes)} ties {sum(len(m) for _, m in holes)} -> {dst}")
    for name, missing in holes:
        print(f"  tie0 {name} missing {missing[:12]}{'...' if len(missing) > 12 else ''}")


if __name__ == "__main__":
    main()
