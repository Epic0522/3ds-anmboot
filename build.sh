#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"; CLANG="${CLANG:-clang}"; OBJCOPY="${OBJCOPY:-llvm-objcopy}"
PY="${PYTHON:-}"; if [[ -z "$PY" ]]; then if python3 -c "" >/dev/null 2>&1; then PY=python3; else PY=python; fi; fi
MODE=standard
CONSOLE=3ds
for arg in "$@"; do
  case "$arg" in
    -o) MODE=old3ds ;;
    -2) CONSOLE=2ds ;;
    *)
      echo "usage: ./build.sh [-2] [-o]" >&2
      echo "  -2  build for the 2DS / New 2DS XL (default: 3DS)" >&2
      echo "  -o  build the Old 3DS optimized no-wave variant" >&2
      exit 2 ;;
  esac
done
GLYPH=3; PREFIX=3ds-anmboot; CONSOLE_DEF=''
if [[ "$CONSOLE" == 2ds ]]; then GLYPH=2; PREFIX=2ds-anmboot; CONSOLE_DEF='-DANMBOOT_2DS=1'; fi
rm -rf "$ROOT/build"; mkdir -p "$ROOT/build/arm9" "$ROOT/build/arm11"
# Rebuild canonical runtime assets. Old 3DS mode intentionally omits the glow
# bank entirely, reducing both ARM11 work and the FIRM payload copied at boot.
if [[ "$MODE" == standard ]]; then "$PY" "$ROOT/tools/generate_official_glow.py"; fi
"$PY" "$ROOT/tools/generate_three_bank.py" --glyph "$GLYPH"
if [[ "$MODE" == old3ds ]]; then
  CF='-ffreestanding -fno-builtin -fno-stack-protector -fno-exceptions -O2 -Wall -Wextra -Wno-unused-parameter -marm'
  O3DS_DEF='-DANMBOOT_OLD3DS=1'
else
  CF='-ffreestanding -fno-builtin -fno-stack-protector -fno-exceptions -Os -Wall -Wextra -Wno-unused-parameter -marm'
  O3DS_DEF=''
fi
for f in start.S launchstub.S sdmmc.c fat32.c firm.c main.c; do $CLANG --target=arm-none-eabi -mcpu=arm946e-s -march=armv5te $CF -I"$ROOT/common" -I"$ROOT/arm9" -c "$ROOT/arm9/$f" -o "$ROOT/build/arm9/${f%.*}.o"; done
$CLANG --target=arm-none-eabi -mcpu=arm946e-s -march=armv5te $CF -I"$ROOT/common" -c "$ROOT/common/minilib.c" -o "$ROOT/build/arm9/minilib.o"
$CLANG --target=arm-none-eabi -mcpu=arm946e-s -march=armv5te -nostdlib -fuse-ld=lld -Wl,-T,"$ROOT/arm9/link.ld",--gc-sections "$ROOT"/build/arm9/*.o -o "$ROOT/build/arm9.elf"; $OBJCOPY -O binary "$ROOT/build/arm9.elf" "$ROOT/build/arm9.bin"
for f in start.S assets.c native_anim.c gfx.c main.c; do $CLANG --target=arm-none-eabi -mcpu=mpcore -march=armv6k $CF $O3DS_DEF $CONSOLE_DEF ${ARM11_EXTRA_CFLAGS:-} -I"$ROOT/common" -I"$ROOT/arm11" -c "$ROOT/arm11/$f" -o "$ROOT/build/arm11/${f%.*}.o"; done
$CLANG --target=arm-none-eabi -mcpu=mpcore -march=armv6k $CF $O3DS_DEF $CONSOLE_DEF -I"$ROOT/common" -c "$ROOT/common/minilib.c" -o "$ROOT/build/arm11/minilib.o"
$CLANG --target=arm-none-eabi -mcpu=mpcore -march=armv6k -nostdlib -fuse-ld=lld -Wl,-T,"$ROOT/arm11/link.ld",--gc-sections "$ROOT"/build/arm11/*.o -o "$ROOT/build/arm11.elf"; $OBJCOPY -O binary "$ROOT/build/arm11.elf" "$ROOT/build/arm11.bin"
if [[ "$MODE" == old3ds ]]; then
  "$PY" "$ROOT/tools/pack_firm.py" --arm9 "$ROOT/build/arm9.bin" --arm11 "$ROOT/build/arm11.bin" --arm11-addr 0x1FFB0000 \
    --data2 "$ROOT/arm11/three_bank.bin" --data2-addr 0x23100000 \
    -o "$ROOT/$PREFIX-o3ds.firm"
else
  "$PY" "$ROOT/tools/pack_firm.py" --arm9 "$ROOT/build/arm9.bin" --arm11 "$ROOT/build/arm11.bin" --arm11-addr 0x1FFB0000 \
    --data "$ROOT/arm11/official_glow.bin" --data-addr 0x23000000 \
    --data2 "$ROOT/arm11/three_bank.bin" --data2-addr 0x23100000 \
    -o "$ROOT/$PREFIX.firm"
fi
