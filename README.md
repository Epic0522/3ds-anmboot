# 3ds-anmboot

Animated Nintendo 3DS and 2DS software-launch logo boot wrapper with concurrent Luma3DS loading.

Builds are available for the **3DS** family and for the **2DS** family (2DS and New 2DS XL). Use the build that matches your console.

### [Known Issues](KNOWN_ISSUES.md)


## Installation

`3ds-anmboot` sits in front of Luma3DS. The SD card root `boot.firm` becomes 3ds-anmboot, while the original Luma3DS `boot.firm` is moved into `/anmboot/`.

**2DS / New 2DS XL:** everywhere this guide says `3ds-anmboot`, use `2ds-anmboot` instead (the `2ds-anmboot.firm` file from the 2DS build).

1. On the root of your 3DS SD card, create a folder named:

   ```text
   anmboot
   ```

2. Take your original `boot.firm` and place it inside that folder as:

   ```text
   /anmboot/boot.firm
   ```

3. Take the `3ds-anmboot.firm` from this release and rename it to:

   ```text
   boot.firm
   ```

4. Put that renamed file in the root of the SD card:

   ```text
   /boot.firm
   ```

The final SD layout should look like this:

```text
SD:/
├── boot.firm              <- 3ds-anmboot (renamed from 3ds-anmboot.firm)
└── anmboot/
    └── boot.firm          <- original Luma3DS boot.firm
```

On a normal boot, 3ds-anmboot plays the Nintendo 3DS launch animation while Luma3DS performs its ARM9-side startup work, then hands control over to Luma. The 2DS build plays the Nintendo 2DS launch animation instead. Normal Luma boot-key behavior is preserved: when boot keys are held, the wrapper falls back to Luma's own ARM11 helper.

### NOTE: if you want to update your CFW(boot.firm) do not update via universal-updater(db) or any other homebrew store, as it would replace 3dsanmboot, instead transfer it via ftpd or by manually taking out the sd to `/anmboot/` and replace the existing boot.firm there

## Build

Requirements:

- Python 3
- NumPy
- Pillow
- Clang with ARM targets
- LLD
- `llvm-objcopy`

On Windows, install the LLVM tools with `winget install LLVM.LLVM` (if you are in powershell you can add the PATH manually by executing `$env:Path += ";C:\Program Files\LLVM\bin"`), then do `.\build.bat` and choose one of the four builds from the menu. Run `.\build.bat -dev` to build all four.

### 3DS

Build the standard 3DS version (red wave rendering) from the project root:

```sh
./build.sh
```

For **Old 3DS / Old 3DS XL**, an optional lightweight build removes all red-wave rendering:

```sh
./build.sh -o
```

### 2DS / New 2DS XL

Build the standard 2DS version (red wave rendering) from the project root:

```sh
./build.sh -2
```

For **Old 2DS**, an optional lightweight build removes all red-wave rendering:

```sh
./build.sh -2 -o
```

### Outputs

```text
./build.sh          -> 3ds-anmboot.firm
./build.sh -o       -> 3ds-anmboot-o3ds.firm
./build.sh -2       -> 2ds-anmboot.firm
./build.sh -2 -o    -> 2ds-anmboot-o3ds.firm
```

`build.sh` regenerates both runtime animation banks from the canonical source assets before compiling:

- `arm11/official_glow.bin` from the original BCLIM/BCLYT/BCLAN data in `tools/official_assets/`
- `arm11/three_bank.bin` and `arm11/three_bank.h` from the native logo assets/animation tables

`arm11/assets.c` contains both red logo glyphs (`logo_3_native_a` for 3DS and `logo_2_native_a` for 2DS). The 2DS builds select the 2 glyph with `-DANMBOOT_2DS=1`, and `tools/generate_three_bank.py` bakes the matching glyph via `--glyph`.


## Behavior

- Loads Luma from `/anmboot/boot.firm`.
- Preserves normal Luma boot-key behavior by falling back to Luma's own ARM11 helper when boot keys are held.
- When using chainloader to map other firms like `X_luma13.3.firm` `B_open_agb_firm.firm`, the boot screen will not be displayed.

## Source layout

```text
arm9/                 ARM9 loader, FAT32/SD access, FIRM loading and launch
arm11/                ARM11 renderer, handoff logic and native logo assets
common/               shared bare-metal helpers/types
tools/                offline animation-bank generators and FIRM packer
tools/official_assets canonical first-party layout/animation/BCLIM inputs
docs/                 reverse-engineering notes retained for reference
```
