@echo off
setlocal
cd /d "%~dp0"
set "ROOT=%~dp0"
if not defined CLANG set "CLANG=clang"
if not defined OBJCOPY set "OBJCOPY=llvm-objcopy"

where "%CLANG%" >nul 2>&1
if errorlevel 1 (
  echo clang was not found. Install LLVM and add it to PATH, then run this again.
  pause
  exit /b 1
)
where "%OBJCOPY%" >nul 2>&1
if errorlevel 1 (
  echo llvm-objcopy was not found. Install LLVM and add it to PATH, then run this again.
  pause
  exit /b 1
)
if not defined PYTHON (
  python3 -c "" >nul 2>&1
  if errorlevel 1 (set "PYTHON=python") else (set "PYTHON=python3")
)
"%PYTHON%" -c "" >nul 2>&1
if errorlevel 1 (
  echo Python 3 was not found. Install it with NumPy and Pillow, then run this again.
  pause
  exit /b 1
)

if /i "%~1"=="-dev" goto dev

echo Select a build:
echo   1  3DS, red wave rendering       (3ds-anmboot.firm)
echo   2  3DS, no wave, optimized       (3ds-anmboot-o3ds.firm)
echo   3  2DS, red wave rendering       (2ds-anmboot.firm)
echo   4  2DS, no wave, optimized       (2ds-anmboot-o3ds.firm)
echo.
set "CHOICE="
set /p "CHOICE=Enter 1-4: "

if "%CHOICE%"=="1" (set "ARGS=" & goto build)
if "%CHOICE%"=="2" (set "ARGS=-o" & goto build)
if "%CHOICE%"=="3" (set "ARGS=-2" & goto build)
if "%CHOICE%"=="4" (set "ARGS=-2 -o" & goto build)

echo Invalid choice: %CHOICE%
pause
exit /b 1

:build
call :make %ARGS%
if errorlevel 1 goto fail
echo.
echo Build finished. The .firm file is in this folder.
pause
exit /b 0

:dev
call :make
if errorlevel 1 goto fail
call :make -o
if errorlevel 1 goto fail
call :make -2
if errorlevel 1 goto fail
call :make -2 -o
if errorlevel 1 goto fail
echo.
echo All four builds finished. The .firm files are in this folder.
pause
exit /b 0

:fail
echo.
echo Build failed.
pause
exit /b 1

:make
set "MODE=standard"
set "CONSOLE=3ds"
if "%~1"=="-o" set "MODE=old3ds"
if "%~2"=="-o" set "MODE=old3ds"
if "%~1"=="-2" set "CONSOLE=2ds"
if "%~2"=="-2" set "CONSOLE=2ds"
if "%CONSOLE%"=="2ds" (
  set "GLYPH=2"
  set "PREFIX=2ds-anmboot"
  set "CONSOLEDEF=-DANMBOOT_2DS=1"
) else (
  set "GLYPH=3"
  set "PREFIX=3ds-anmboot"
  set "CONSOLEDEF="
)
if "%MODE%"=="old3ds" (
  set "CF=-ffreestanding -fno-builtin -fno-stack-protector -fno-exceptions -O2 -Wall -Wextra -Wno-unused-parameter -marm"
  set "O3DEF=-DANMBOOT_OLD3DS=1"
) else (
  set "CF=-ffreestanding -fno-builtin -fno-stack-protector -fno-exceptions -Os -Wall -Wextra -Wno-unused-parameter -marm"
  set "O3DEF="
)

if exist "%ROOT%build" rmdir /s /q "%ROOT%build"
mkdir "%ROOT%build\arm9"
mkdir "%ROOT%build\arm11"

if "%MODE%"=="standard" (
  "%PYTHON%" "%ROOT%tools\generate_official_glow.py"
  if errorlevel 1 exit /b 1
)
"%PYTHON%" "%ROOT%tools\generate_three_bank.py" --glyph %GLYPH%
if errorlevel 1 exit /b 1

set "A9=--target=arm-none-eabi -mcpu=arm946e-s -march=armv5te"
set "A11=--target=arm-none-eabi -mcpu=mpcore -march=armv6k"

"%CLANG%" %A9% %CF% -I"%ROOT%common" -I"%ROOT%arm9" -c "%ROOT%arm9\start.S" -o "%ROOT%build\arm9\start.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% %CF% -I"%ROOT%common" -I"%ROOT%arm9" -c "%ROOT%arm9\launchstub.S" -o "%ROOT%build\arm9\launchstub.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% %CF% -I"%ROOT%common" -I"%ROOT%arm9" -c "%ROOT%arm9\sdmmc.c" -o "%ROOT%build\arm9\sdmmc.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% %CF% -I"%ROOT%common" -I"%ROOT%arm9" -c "%ROOT%arm9\fat32.c" -o "%ROOT%build\arm9\fat32.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% %CF% -I"%ROOT%common" -I"%ROOT%arm9" -c "%ROOT%arm9\firm.c" -o "%ROOT%build\arm9\firm.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% %CF% -I"%ROOT%common" -I"%ROOT%arm9" -c "%ROOT%arm9\main.c" -o "%ROOT%build\arm9\main.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% %CF% -I"%ROOT%common" -c "%ROOT%common\minilib.c" -o "%ROOT%build\arm9\minilib.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A9% -nostdlib -fuse-ld=lld -Wl,-T,"%ROOT%arm9\link.ld",--gc-sections "%ROOT%build\arm9\fat32.o" "%ROOT%build\arm9\firm.o" "%ROOT%build\arm9\launchstub.o" "%ROOT%build\arm9\main.o" "%ROOT%build\arm9\minilib.o" "%ROOT%build\arm9\sdmmc.o" "%ROOT%build\arm9\start.o" -o "%ROOT%build\arm9.elf"
if errorlevel 1 exit /b 1
"%OBJCOPY%" -O binary "%ROOT%build\arm9.elf" "%ROOT%build\arm9.bin"
if errorlevel 1 exit /b 1

"%CLANG%" %A11% %CF% %O3DEF% %CONSOLEDEF% %ARM11_EXTRA_CFLAGS% -I"%ROOT%common" -I"%ROOT%arm11" -c "%ROOT%arm11\start.S" -o "%ROOT%build\arm11\start.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A11% %CF% %O3DEF% %CONSOLEDEF% %ARM11_EXTRA_CFLAGS% -I"%ROOT%common" -I"%ROOT%arm11" -c "%ROOT%arm11\assets.c" -o "%ROOT%build\arm11\assets.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A11% %CF% %O3DEF% %CONSOLEDEF% %ARM11_EXTRA_CFLAGS% -I"%ROOT%common" -I"%ROOT%arm11" -c "%ROOT%arm11\native_anim.c" -o "%ROOT%build\arm11\native_anim.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A11% %CF% %O3DEF% %CONSOLEDEF% %ARM11_EXTRA_CFLAGS% -I"%ROOT%common" -I"%ROOT%arm11" -c "%ROOT%arm11\gfx.c" -o "%ROOT%build\arm11\gfx.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A11% %CF% %O3DEF% %CONSOLEDEF% %ARM11_EXTRA_CFLAGS% -I"%ROOT%common" -I"%ROOT%arm11" -c "%ROOT%arm11\main.c" -o "%ROOT%build\arm11\main.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A11% %CF% %O3DEF% %CONSOLEDEF% -I"%ROOT%common" -c "%ROOT%common\minilib.c" -o "%ROOT%build\arm11\minilib.o"
if errorlevel 1 exit /b 1
"%CLANG%" %A11% -nostdlib -fuse-ld=lld -Wl,-T,"%ROOT%arm11\link.ld",--gc-sections "%ROOT%build\arm11\assets.o" "%ROOT%build\arm11\gfx.o" "%ROOT%build\arm11\main.o" "%ROOT%build\arm11\minilib.o" "%ROOT%build\arm11\native_anim.o" "%ROOT%build\arm11\start.o" -o "%ROOT%build\arm11.elf"
if errorlevel 1 exit /b 1
"%OBJCOPY%" -O binary "%ROOT%build\arm11.elf" "%ROOT%build\arm11.bin"
if errorlevel 1 exit /b 1

if "%MODE%"=="old3ds" (
  "%PYTHON%" "%ROOT%tools\pack_firm.py" --arm9 "%ROOT%build\arm9.bin" --arm11 "%ROOT%build\arm11.bin" --arm11-addr 0x1FFB0000 --data2 "%ROOT%arm11\three_bank.bin" --data2-addr 0x23100000 -o "%ROOT%%PREFIX%-o3ds.firm"
) else (
  "%PYTHON%" "%ROOT%tools\pack_firm.py" --arm9 "%ROOT%build\arm9.bin" --arm11 "%ROOT%build\arm11.bin" --arm11-addr 0x1FFB0000 --data "%ROOT%arm11\official_glow.bin" --data-addr 0x23000000 --data2 "%ROOT%arm11\three_bank.bin" --data2-addr 0x23100000 -o "%ROOT%%PREFIX%.firm"
)
if errorlevel 1 exit /b 1
exit /b 0
