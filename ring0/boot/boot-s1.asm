[BITS 16]
[org 0x7c00]

ADDRESS equ 0x7e00
READ_SECTORS equ 4      ; 2048 bytes read.
STARTING_INDEX equ 2

boot_start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    sti
    mov [BOOT_DRIVE], dl

load_disk:
    mov BX, ADDRESS
    mov ah, 0x02
    mov al, READ_SECTORS
    mov ch, 0
    mov cl, STARTING_INDEX
    mov dh, 0
    mov dl, [BOOT_DRIVE]
    int 0x13
    jc disk_error
    cmp al, READ_SECTORS
    jne disk_error

load_stage_2:
    mov dl, [BOOT_DRIVE]
    jmp 0x0000:ADDRESS

disk_error:
    jmp $

BOOT_DRIVE db 0
times 510-($-$$) db 0
dw 0xAA55