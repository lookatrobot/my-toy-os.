# creating .bin file from .asm:
nasm -f bin ring0/boot/bootloader.asm -o ring0/boot/bootloader.bin

# converting .bin file into floppy.img.
$boot = [System.IO.File]::ReadAllBytes("ring0/boot/bootloader.bin")

# 1.44 MB floppy.img.

$floppy = New-Object byte[] 1474560

[Array]::Copy($boot, 0, $floppy, 0, $boot.Length)

[System.IO.File]::WriteAllBytes("floppy.img", $floppy)

Write-Host "floppy.img created successfully! Starting Bochs..." -ForegroundColor Green

# bochs running command.
& "C:\Program Files\Bochs-3.1\bochs.exe" -dbg_gui -q -f bochsrc.txt