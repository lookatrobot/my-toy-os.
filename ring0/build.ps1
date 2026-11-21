# Anchor paths to the script's directory (os/bochs-config)
$scriptDir = $PSScriptRoot
$bootAsm   = Join-Path $scriptDir "..\ring0\boot\bootloader.asm"
$bootBin   = Join-Path $scriptDir "..\ring0\boot\bootloader.bin"
$floppyImg = Join-Path $scriptDir "floppy.img"
$bochsrc   = Join-Path $scriptDir "bochsrc.txt"

# Creating .bin file from .asm
nasm -f bin $bootAsm -o $bootBin
if ($LASTEXITCODE -ne 0) {
    throw "NASM assembly failed with exit code $LASTEXITCODE."
}

# Converting .bin file into a 1.44 MB floppy.img
$boot = [System.IO.File]::ReadAllBytes($bootBin)
$floppy = New-Object byte[] 1474560

if ($boot.Length -gt $floppy.Length) {
    throw "Bootloader binary ($($boot.Length) bytes) exceeds 1.44 MB floppy size."
}

[Array]::Copy($boot, 0, $floppy, 0, $boot.Length)
[System.IO.File]::WriteAllBytes($floppyImg, $floppy)

Write-Host "floppy.img created successfully! Starting Bochs..." -ForegroundColor Green

# Running Bochs
& "C:\Program Files\Bochs-3.1\bochs.exe" -dbg_gui -q -f $bochsrc
