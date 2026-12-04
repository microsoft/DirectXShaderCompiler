#!/usr/bin/env python3

import argparse
import re
import xml.etree.ElementTree as ET
from pathlib import Path

def sanitize_c_ident(name: str) -> str:
    return re.sub(r"[^0-9A-Za-z_]", "_", name)

def main() -> None:
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("-r", dest="rc_dir", default=".")
    parser.add_argument("-h", dest="hdr_dir", default=".")
    parser.add_argument("-p", dest="prefix", default="")
    parser.add_argument("-z", dest="base_name", default=None)
    parser.add_argument("-um", action="store_true")
    parser.add_argument("-km", action="store_true")
    parser.add_argument("manifest")
    args, _ = parser.parse_known_args()

    man_path = Path(args.manifest)
    base_name = args.base_name or man_path.stem
    hdr_dir = Path(args.hdr_dir)
    rc_dir = Path(args.rc_dir)
    hdr_dir.mkdir(parents=True, exist_ok=True)
    rc_dir.mkdir(parents=True, exist_ok=True)

    tree = ET.parse(man_path)
    root = tree.getroot()
    ns = {"e": "http://schemas.microsoft.com/win/2004/08/events"}

    guard = f"_{sanitize_c_ident(base_name).upper()}_H_"
    lines = [
        f"#ifndef {guard}",
        f"#define {guard}",
        "#include <windows.h>",
        "",
        "// ETW tracing is disabled when mc.exe is unavailable (no WEVT_TEMPLATE resource).",
        "",
    ]

    for provider in root.findall(".//e:provider", ns):
        prov_api = sanitize_c_ident(provider.attrib["name"])

        lines += [
            f"#define EventRegister{prov_api}() ((ULONG)ERROR_SUCCESS)",
            f"#define EventUnregister{prov_api}() ((ULONG)ERROR_SUCCESS)",
            "",
        ]

        templates = {}
        for tmpl in provider.findall(".//e:template", ns):
            tid = tmpl.attrib["tid"]
            templates[tid] = [d.attrib["name"] for d in tmpl.findall("e:data", ns)]

        for event in provider.findall(".//e:event", ns):
            esym = f"{args.prefix}{event.attrib['symbol']}"
            fields = templates.get(event.attrib.get("template"), [])

            if not fields:
                lines.append(f"#define {esym}() ((ULONG)ERROR_SUCCESS)")
            else:
                arg_names = ", ".join(fields)
                void_casts = ", ".join(f"(void)({f})" for f in fields)
                lines.append(f"#define {esym}({arg_names}) ({void_casts}, (ULONG)ERROR_SUCCESS)")

        lines.append("")

    lines.append(f"#endif // {guard}")

    (hdr_dir / f"{base_name}.h").write_text("\n".join(lines) + "\n", encoding="utf-8")
    (rc_dir / f"{base_name}.rc").write_text(
        "// ETW resources omitted: mc.exe is unavailable; tracing macros are no-ops.\n",
        encoding="utf-8",
    )
    (rc_dir / f"{base_name}TEMP.bin").write_bytes(b"")
    (rc_dir / f"{base_name}_msg00001.bin").write_bytes(b"")
    (rc_dir / f"{base_name}_MSG00001.bin").write_bytes(b"")

if __name__ == "__main__":
    main()
