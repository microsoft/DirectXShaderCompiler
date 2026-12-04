#!/usr/bin/env python3

import argparse
import re
import uuid
import xml.etree.ElementTree as ET
from pathlib import Path

WIN_LEVELS = {
    "win:LogAlways": 0,
    "win:Critical": 1,
    "win:Error": 2,
    "win:Warning": 3,
    "win:Informational": 4,
    "win:Verbose": 5,
}

WIN_OPCODES = {
    "win:Info": 0,
    "win:Start": 1,
    "win:Stop": 2,
    "win:DC_Start": 3,
    "win:DC_Stop": 4,
    "win:Extension": 5,
    "win:Reply": 6,
    "win:Resume": 7,
    "win:Suspend": 8,
    "win:Send": 9,
}


def guid_to_c_struct(guid_str: str) -> str:
    u = uuid.UUID(guid_str.strip("{}"))
    b = u.bytes_le
    d1 = int.from_bytes(b[0:4], "little")
    d2 = int.from_bytes(b[4:6], "little")
    d3 = int.from_bytes(b[6:8], "little")
    d4 = ", ".join(f"0x{x:02x}" for x in b[8:16])
    return f"{{0x{d1:08x}, 0x{d2:04x}, 0x{d3:04x}, {{{d4}}}}}"


def sanitize_c_ident(name: str) -> str:
    return re.sub(r"[^0-9A-Za-z_]", "_", name)


def resolve_int(val: str, lookup: dict) -> str:
    if not val:
        return "0"
    return str(lookup.get(val, val))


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
        "#include <evntprov.h>",
        "",
    ]

    for provider in root.findall(".//e:provider", ns):
        prov_sym = sanitize_c_ident(provider.attrib["symbol"])
        prov_api = sanitize_c_ident(provider.attrib["name"])
        guid = guid_to_c_struct(provider.attrib["guid"])
        reg_handle = f"{prov_sym}Handle"

        channels = {c.attrib["chid"]: str(idx + 16) for idx, c in enumerate(provider.findall(".//e:channel", ns))}
        tasks = {t.attrib["name"]: t.attrib["value"] for t in provider.findall(".//e:task", ns)}
        opcodes = dict(WIN_OPCODES)
        for op in provider.findall(".//e:opcode", ns):
            opcodes[op.attrib["name"]] = op.attrib["value"]
            if "symbol" in op.attrib:
                opcodes[op.attrib["symbol"]] = op.attrib["value"]
        keywords = {k.attrib["name"]: k.attrib["mask"] for k in provider.findall(".//e:keyword", ns)}

        lines += [
            f"EXTERN_C __declspec(selectany) const GUID {prov_sym} = {guid};",
            f"EXTERN_C __declspec(selectany) REGHANDLE {reg_handle} = 0;",
            f"#define EventRegister{prov_api}() EventRegister(&{prov_sym}, NULL, NULL, &{reg_handle})",
            f"#define EventUnregister{prov_api}() (EventUnregister({reg_handle}), {reg_handle} = 0)",
            "",
        ]

        templates = {}
        for tmpl in provider.findall(".//e:template", ns):
            tid = tmpl.attrib["tid"]
            templates[tid] = [
                {
                    "name": d.attrib["name"],
                    "inType": d.attrib.get("inType", ""),
                    "length": d.attrib.get("length", ""),
                }
                for d in tmpl.findall("e:data", ns)
            ]

        for event in provider.findall(".//e:event", ns):
            esym = f"{args.prefix}{event.attrib['symbol']}"
            eid = event.attrib["value"]
            ever = event.attrib.get("version", "0")
            echan = resolve_int(event.attrib.get("channel", ""), channels)
            elvl = resolve_int(event.attrib.get("level", ""), WIN_LEVELS)
            etask = resolve_int(event.attrib.get("task", ""), tasks)
            eop = resolve_int(event.attrib.get("opcode", ""), opcodes)
            ekey = resolve_int(event.attrib.get("keywords", ""), keywords)
            fields = templates.get(event.attrib.get("template"), [])

            desc = f"{esym}_Desc"
            lines.append(
                f"EXTERN_C __declspec(selectany) const EVENT_DESCRIPTOR {desc} = "
                f"{{{eid}, {ever}, {echan}, {elvl}, {etask}, {eop}, {ekey}}};"
            )

            if not fields:
                lines.append(
                    f"#define {esym}() ({reg_handle} ? EventWrite({reg_handle}, &{desc}, 0, NULL) : ERROR_SUCCESS)"
                )
            else:
                arg_names = ", ".join(f["name"] for f in fields)
                lines.append(f"#define {esym}({arg_names}) do {{ \\")
                lines.append(f"  if ({reg_handle}) {{ \\")
                lines.append(f"    EVENT_DATA_DESCRIPTOR _edata[{len(fields)}]; \\")
                for idx, f in enumerate(fields):
                    fname = f["name"]
                    ftype = f["inType"]
                    flen = f["length"]
                    if ftype == "win:Binary" and flen:
                        lines.append(f"    EventDataDescCreate(&_edata[{idx}], ({fname}), (ULONG)({flen})); \\")
                    elif ftype == "win:UnicodeString":
                        lines.append(
                            f"    EventDataDescCreate(&_edata[{idx}], ({fname}) ? ({fname}) : L\"\", "
                            f"({fname}) ? (ULONG)((wcslen({fname}) + 1) * sizeof(wchar_t)) : sizeof(wchar_t)); \\"
                        )
                    elif ftype == "win:AnsiString":
                        lines.append(
                            f"    EventDataDescCreate(&_edata[{idx}], ({fname}) ? ({fname}) : \"\", "
                            f"({fname}) ? (ULONG)(strlen({fname}) + 1) : 1); \\"
                        )
                    else:
                        lines.append(f"    EventDataDescCreate(&_edata[{idx}], &({fname}), sizeof({fname})); \\")
                lines.append(f"    EventWrite({reg_handle}, &{desc}, {len(fields)}, _edata); \\")
                lines.append("  } \\")
                lines.append("} while (0)")
            lines.append("")

    lines.append(f"#endif // {guard}")

    (hdr_dir / f"{base_name}.h").write_text("\n".join(lines) + "\n", encoding="utf-8")
    (rc_dir / f"{base_name}.rc").write_text("// Generated ETW resource stub\n", encoding="utf-8")
    (rc_dir / f"{base_name}TEMP.bin").write_bytes(b"")
    (rc_dir / f"{base_name}_msg00001.bin").write_bytes(b"")
    (rc_dir / f"{base_name}_MSG00001.bin").write_bytes(b"")


if __name__ == "__main__":
    main()
