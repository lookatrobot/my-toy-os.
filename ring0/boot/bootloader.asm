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

; clear screen.
    mov ax, 0x0003
    int 0x10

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
    xor bp, bp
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

; CHS read: read 1 sector.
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

; inform BIOS of target processor mode:

    mov ax, 0xEC00
;    mov bl, 0x01
;    int 0x15

; disable maskable interrupts (INTR) & Non-Maskable Interrupts (NMI).
    cli
    in al, 0x70
    mov al, 0x80 ; NMI disabled bit 7 = 1
    out 0x70, al
    in al, 0x71

; switched to protected-mode:

load_pm:
    lgdt [gdt_descriptor]
    mov eax, cr0        ; PE bit 1.
    or al, 1
    mov cr0, eax

    jmp 0x08:reload_cs

; gdt implementation:

gdt_start:
    ; index 0 null discriptor.  dd = 4 bytes.
    dd 0x00000000
    dd 0x00000000

    ; code segment discriptor:      entry = discriptor, both are same.
    dw 0xFFFF       ; limit 0-15 = 16 bits covered.
    dw 0x0000       ; base  0-15 = 16 bits covered.
    db 0x00         ; base  16-23 = 8 bits covered.
    db 10011011b    ; access bytes in binary. 0x9B.
    db 11001111b    ; flags = 4 bits + limit 16-19.
    db 0x00         ; base bits 24-31.

    ; data segment discriptor:
    dw 0xFFFF       ; limit 0-15 = 16 bits covered.
    dw 0x0000       ; base  0-15 = 16 bits covered.
    db 0x00         ; base  16-23 = 8 bits covered.
    db 10010011b    ; access bytes in binary.
    db 11001111b    ; flags = 4 bits + limit 16-19.
    db 0x00         ; base bits 24-31.

gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

[BITS 32]
reload_cs:
    mov ax, 0x10        ; data segment selector. entry = 2: 2 x 8 = 16 = 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax    

    mov ebp, 0x9C000
    mov esp, ebp

; --- 1. VGA se cursor ki current position parho (cell number) ---
    mov dx, 0x3D4
    mov al, 0x0E        ; register 0x0E = cursor position high byte
    out dx, al
    inc dx              ; dx = 0x3D5 (data port)
    in al, dx
    mov bh, al
    dec dx              ; dx = 0x3D4
    mov al, 0x0F        ; register 0x0F = cursor position low byte
    out dx, al
    inc dx
    in al, dx
    mov bl, al
    movzx ebx, bx       ; EBX = cursor cell number (0 = top-left)

; --- 2. cell number se video memory ka address nikalo ---
    lea edi, [0xB8000 + ebx*2]   ; har cell 2 bytes (char + color)

; --- 3. string print karo ---
    cld
    mov esi, msg
    mov ah, 0x0A        ; green on black
.print:
    lodsb               ; AL = [ESI], ESI++
    test al, al
    jz .print_done
    mov [edi], ax       ; AL = char, AH = color
    add edi, 2
    inc ebx             ; cursor ek cell aage
    jmp .print

; --- 4. cursor ko string ke baad wali jagah par le jao ---
.print_done:
    mov dx, 0x3D4
    mov al, 0x0F
    out dx, al
    inc dx
    mov al, bl
    out dx, al
    dec dx
    mov al, 0x0E
    out dx, al
    inc dx
    mov al, bh
    out dx, al

.halt:
    hlt
    jmp .halt

msg db "bootloader works good :D", 0

boot_drive db 0
mem_region_count dw 0

times 510-($-$$) db 0
dw 0xAA55
