#!/usr/bin/env python3
"""Check the STM32F429 Pascal register maps against ST's official header.

Usage: check_registers.py <clone of github.com/STMicroelectronics/cmsis_device_f4>

Compares base addresses, register offsets, bit masks, interrupt numbers and the
vector table. Also rejects "packed record" and absolute pointers, because FPC
turns both into wrong register accesses.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "src" / "stm32f4"
BLOCKS = {
    "TRCC_HW": "RCC_TypeDef", "TFLASH_HW": "FLASH_TypeDef",
    "TPWR_HW": "PWR_TypeDef", "TIWDG_HW": "IWDG_TypeDef",
    "TGPIO_HW": "GPIO_TypeDef", "TUART_HW": "USART_TypeDef",
    "TSPI_HW": "SPI_TypeDef", "TCAN_HW": "CAN_TypeDef",
    "TCAN_TX_MAILBOX": "CAN_TxMailBox_TypeDef",
    "TCAN_RX_FIFO": "CAN_FIFOMailBox_TypeDef",
    "TCAN_FILTER": "CAN_FilterRegister_TypeDef",
}
# Core registers (ARM) and names that are ours, not ST's
OWN = {"GPIO_STRIDE", "SYSTICK_BASE", "FLASH_ACR_LATENCY_5WS"}


def c_structs(text):
    structs = {}
    for body, name in re.findall(r"typedef struct\s*\{(.*?)\}\s*(\w+);", text, re.S):
        body = re.sub(r"/\*.*?\*/", "", body, flags=re.S)
        offset, fields = 0, {}
        for ctype, field, count in re.findall(
                r"(?:__IO\s+)?(\w+)\s+(\w+)\s*(?:\[(\d+)\w*\])?\s*;", body):
            size = {"uint32_t": 4, "uint16_t": 2, "uint8_t": 1}.get(ctype)
            if size is None:
                size = structs[ctype][1] if ctype in structs else 0
            if not field.upper().startswith("RESERVED"):
                fields[field.lower()] = offset
            offset += size * int(count or 1)
        structs[name] = (fields, offset)
    return structs


def pas_structs(text):
    structs = {}
    for name, body in re.findall(r"(\w+) = record\n(.*?)\n  end;", text, re.S):
        offset, fields = 0, {}
        for field, high, ptype in re.findall(
                r"(\w+): (?:array\[0\.\.(\d+)\] of )?(\w+);", body):
            size = 4 if ptype == "LongWord" else structs[ptype][1]
            if not field.startswith("_pad"):
                fields[field] = offset
            offset += size * (int(high) + 1 if high else 1)
        structs[name] = (fields, offset)
    return structs


def c_value(name, macros, seen=()):
    """Evaluate a #define; returns None when it is not a number."""
    if name not in macros or name in seen:
        return None
    expr = re.sub(r"/\*.*?\*/", "", macros[name]).replace("(uint32_t)", "")
    expr = re.sub(r"\b(0x[0-9A-Fa-f]+|\d+)[UuLl]+\b", r"\1", expr)
    for ident in set(re.findall(r"\b[A-Za-z_]\w*\b", expr)):
        value = c_value(ident, macros, seen + (name,))
        if value is None:
            return None
        expr = re.sub(rf"\b{ident}\b", str(value), expr)
    return eval(expr, {"__builtins__": {}}) if re.fullmatch(r"[\s0-9a-fA-FxX()<>|+\-*&~]+", expr) else None


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    cmsis = pathlib.Path(sys.argv[1])
    header = (cmsis / "Include" / "stm32f429xx.h").read_text(errors="replace")
    macros = dict(re.findall(r"^#define[ \t]+(\w+)[ \t]+(.+?)[ \t]*$", header, re.M))
    irqs = {n: int(v) for n, v in re.findall(r"^\s+(\w+_IRQn)\s*=\s*(-?\d+)", header, re.M)}
    errors, checked = [], 0

    c_all = c_structs(header)
    p_all = pas_structs((SRC / "stm32f429.pas").read_text())
    for pas_name, c_name in BLOCKS.items():
        for field, offset in p_all[pas_name][0].items():
            want = c_all[c_name][0].get(field)
            checked += 1
            if want != offset:
                errors.append(f"{pas_name}.{field}: offset {offset:#x}, ST has {want}")

    skipped = []
    for path in sorted(SRC.glob("*.pas")):
        text = path.read_text()
        code = re.sub(r"\{.*?\}", "", text, flags=re.S)
        if re.search(r"packed\s+record", code):
            errors.append(f"{path.name}: packed record breaks register access")
        if re.search(r":\s*P\w+\s+absolute", code):
            errors.append(f"{path.name}: pointer declared absolute")
        for name, value in re.findall(r"^\s+(\w+)\s*=\s*(\$[0-9A-Fa-f]+|\d+);", code, re.M):
            number = int(value[1:], 16) if value.startswith("$") else int(value)
            want = irqs.get(name)
            if want is None:
                want = c_value(name, macros)
            if want is None:
                if re.match(r"(RCC|PWR|FLASH|USART|SPI|CAN|SCB)_\w+_", name) or name.endswith("_BASE"):
                    if name not in OWN:
                        skipped.append(name)
                continue
            checked += 1
            if want != number:
                errors.append(f"{path.name}: {name} = {number:#x}, ST has {want:#x}")

    pattern = r"^\s+\.word\s+(\S+)"
    st = (cmsis / "Source/Templates/gcc/startup_stm32f429xx.s").read_text(errors="replace")
    ours = (SRC / "startup_stm32f429.S").read_text()
    st_vec = re.findall(pattern, st[st.index("g_pfnVectors:"):], re.M)
    our_vec = re.findall(pattern, ours, re.M)
    checked += len(our_vec)
    if st_vec[1:] != our_vec[1:]:
        errors.append("vector table differs from ST's")

    aliases = set(re.findall(r"alias: '(\w+)'", "".join(p.read_text() for p in SRC.glob("*.pas"))))
    for name in sorted(aliases - set(our_vec)):
        errors.append(f"handler {name} is not in the vector table")

    if skipped:
        print("Not in ST's header, not checked:", ", ".join(skipped))
    for error in errors:
        print("ERROR", error)
    print(f"{checked} values checked, {len(errors)} errors")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
