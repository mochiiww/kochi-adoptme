#!/usr/bin/env python3
"""Convert Luau sources (compound assignment) to Lua 5.4 for the headless harness."""
import re, sys, pathlib

HERE = pathlib.Path(__file__).parent


def conv(src: str) -> str:
    out = []
    for line in src.split("\n"):
        guard = 0
        while guard < 4:
            hit = None
            for op in ("+=", "-=", "*=", "/="):
                idx = line.find(op)
                if idx > 0 and line[idx - 1] not in "<>~!=":
                    hit = (idx, op)
                    break
            if not hit:
                break
            guard += 1
            idx, op = hit
            j = idx - 1
            while j >= 0 and line[j] == " ":
                j -= 1
            k = j
            while k >= 0 and (line[k].isalnum() or line[k] in "_."):
                k -= 1
            lhs = line[k + 1:j + 1]
            if not lhs:
                break
            rest = line[idx + len(op):]
            m = re.match(r"^(.*?)(\s+end\b.*)$", rest)
            rhs, tail = (m.group(1), m.group(2)) if m else (rest, "")
            line = line[: k + 1] + f"{lhs} = {lhs} {op[0]} {rhs.strip()}" + tail
        out.append(line)
    return "\n".join(out)


def instrument(libtx: str) -> str:
    kinds = {
        "AddToggle": "toggle", "AddSlider": "slider", "AddInput": "input",
        "AddDropdown": "dropdown", "AddButton": "button", "AddLabel": "label",
    }
    for fn, kind in kinds.items():
        needle = "function T:%s(o)" % fn
        hook = 'function T:%s(o) if LIBTEST then LIBTEST("%s", o) end' % (fn, kind)
        libtx = libtx.replace(needle, hook)
    return libtx


def main():
    lib_src = pathlib.Path("D:/KochiUI_remote.lua")
    if not lib_src.exists():
        print("missing KochiUI source at", lib_src)
        return 1
    libtx = instrument(conv(lib_src.read_text(encoding="utf8")))
    (HERE / "lib54.lua").write_text(libtx, encoding="utf8")
    sc = pathlib.Path("D:/KOCHI_ADOPTME/kooki_adoptme.lua")
    (HERE / "script54.lua").write_text(conv(sc.read_text(encoding="utf8")), encoding="utf8")
    left = libtx.count("+=")
    print(f"converted ok | residual '+=': {left} | hooks: {libtx.count('LIBTEST(')}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
