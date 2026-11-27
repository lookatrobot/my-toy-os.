cssavj


# my-custom-os
this is my own custom-os, i built it so i can understand how os works internally.

`bootloader:`

```
bits 16
org 0x7c00

start:
; set registers.
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    sti

; boot_drive ID preserve.
    mov [boot_drive], dl

; enabling a20_address line.
    
    mov ax, 0x2401
    INT 0x15

    jc a20_failed
    jmp a20_enabled

a20_failed:
    cli 
    hlt

a20_enabled:
    xor ax, ax
    mov es, ax
    xor ebx, ebx
    mov di, 0x0500

; getting memory-regions to alloate free memory:

.loop:
    mov eax, 0x0000E820
    mov ecx, 24
    mov edx, 0x534D4150  
    inc bp  
    int 0x15

    jc .error    ; CF = 1
    cmp eax, 0x534D4150
    jne .error  

    add di, 24
    test ebx, ebx
    jnz .loop    ; EBX = 0 normal ending.

    jmp .loop_done

.error:
    cli
    hlt

.loop_done:
    mov [mem_region_count], bp

; CHS read: read 1 sector (sector 2, cylinder 0, head 0) to 0x0000:0x7E00
    mov ah, 0x02
    mov al, 1          ; 1 sector
    mov ch, 0          ; cylinder 0
    mov cl, 2          ; sector 2 (sector 1 is bootloader at 0x7C00)
    mov dh, 0          ; head 0
    mov dl, [boot_drive]

    xor bx, bx
    mov es, bx
    mov bx, 0x7E00     ; target buffer offset

    int 0x13
    jc hang            ; CF = 1 means read error
    cmp al, 1          ; verify 1 sector actually read
    jne hang

    jmp not_hang
hang:
    cli
    hlt
    
not_hang:

boot_drive db 0
mem_region_count dw 0

times 510-($-$$) db 0
dw 0xAA55
```

