# Paths: script ki directory (os/bochs-config) se
$scriptDir = $PSScriptRoot
$bootDir   = Join-Path $scriptDir "..\ring0\boot"

$stage1Asm = Join-Path $bootDir "boot-s1.asm"
$stage1Bin = Join-Path $bootDir "boot-s1.bin"
$stage2Asm = Join-Path $bootDir "boot-s2.asm"
$stage2Bin = Join-Path $bootDir "boot-s2.bin"

$kernelEntryAsm = Join-Path $bootDir "kernel_entry.asm"
$kernelEntryObj = Join-Path $bootDir "kernel_entry.o"
$kernelC        = Join-Path $bootDir "kernel.c"
$kernelObj      = Join-Path $bootDir "kernel.o"
$kernelBin      = Join-Path $bootDir "kernel.bin"

$floppyImg = Join-Path $scriptDir "floppy.img"
$bochsrc   = Join-Path $scriptDir "bochsrc.txt"

# Disk layout
$SectorSize    = 512
$Stage2Sectors = 4       # sectors 2-5
$KernelSectors = 13      # sectors 6-18 (ek track)
$FloppySize    = 1474560 # 1.44 MB
$KernelAddress = "0x10000"

# .asm se flat .bin banane wala helper (stage 1 aur 2 ke liye)
function Build-Asm($src, $out) {
    nasm -f bin $src -o $out
    if ($LASTEXITCODE -ne 0) {
        throw "NASM failed for $src (exit code $LASTEXITCODE)."
    }
}

# Stage 1 aur Stage 2
Build-Asm $stage1Asm $stage1Bin
Build-Asm $stage2Asm $stage2Bin

# Kernel: entry stub (asm) + kernel.c, phir link
nasm -f elf32 $kernelEntryAsm -o $kernelEntryObj
if ($LASTEXITCODE -ne 0) { throw "NASM failed for kernel_entry.asm." }

$kernelS = Join-Path $bootDir "kernel.s"

i386-elf-gcc -ffreestanding -S $kernelC -o $kernelS
if ($LASTEXITCODE -ne 0) { throw "i386-elf-gcc failed for kernel.c." }

i386-elf-as $kernelS -o $kernelObj
if ($LASTEXITCODE -ne 0) { throw "i386-elf-as failed for kernel.s." }

# kernel_entry.o pehle, taake binary ka pehla byte stub ka ho
i386-elf-ld -o $kernelBin -Ttext $KernelAddress --oformat binary $kernelEntryObj $kernelObj
if ($LASTEXITCODE -ne 0) { throw "i386-elf-ld failed." }

$stage1 = [System.IO.File]::ReadAllBytes($stage1Bin)
$stage2 = [System.IO.File]::ReadAllBytes($stage2Bin)
$kernel = [System.IO.File]::ReadAllBytes($kernelBin)

# Size checks
if ($stage1.Length -ne $SectorSize) {
    throw "Stage 1 must be exactly $SectorSize bytes, got $($stage1.Length)."
}
if ($stage2.Length -ne ($Stage2Sectors * $SectorSize)) {
    throw "Stage 2 must be exactly $($Stage2Sectors * $SectorSize) bytes, got $($stage2.Length)."
}
if ($kernel.Length -gt ($KernelSectors * $SectorSize)) {
    throw "Kernel ($($kernel.Length) bytes) is larger than $KernelSectors sectors."
}

# Kernel ko 13 sectors tak pad karo (zero bytes)
$kernelPadded = New-Object byte[] ($KernelSectors * $SectorSize)
[Array]::Copy($kernel, 0, $kernelPadded, 0, $kernel.Length)

# Floppy image: stage1 | stage2 | kernel
$floppy = New-Object byte[] $FloppySize
$stage2Offset = $SectorSize                           # sector 2
$kernelOffset = (1 + $Stage2Sectors) * $SectorSize    # sector 6 = 2560

[Array]::Copy($stage1,       0, $floppy, 0,             $stage1.Length)
[Array]::Copy($stage2,       0, $floppy, $stage2Offset, $stage2.Length)
[Array]::Copy($kernelPadded, 0, $floppy, $kernelOffset, $kernelPadded.Length)
[System.IO.File]::WriteAllBytes($floppyImg, $floppy)

Write-Host "floppy.img created: stage1=sector 1, stage2=sectors 2-5, kernel=sector 6+ ($($kernel.Length) bytes, padded to $KernelSectors sectors)" -ForegroundColor Green

# Bochs run
& "C:\Program Files\Bochs-3.1\bochs.exe" -dbg_gui -q -f $bochsrc