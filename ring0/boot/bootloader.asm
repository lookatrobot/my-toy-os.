[BITS 16]
org 0x7c00

KERNEL_OFFSET equ 0x1000
CODE_SEG equ 0x08
DATA_SEG equ 0x10

boot_start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    sti
    mov [BOOT_DRIVE], dl
    mov si, MSG_REAL_MODE
    call print_string
    call load_kernel
    call a20_check

    call switch_to_pm
    jmp $

a20_check:
    mov si, MSG_A20_CHECK_LOAD
    call print_string
    pushf                         
    push ds                       
    push es                     
    push di
    push si
    cli                            
    xor ax, ax                 
    mov es, ax
    mov di, 0x0500
    mov ax, 0xffff      
    mov ds, ax
    mov si, 0x0510
    mov al, byte [es:di]     
    push ax                      
    mov al, byte [ds:si]      
    push ax 
    mov byte [es:di], 0x00    
    mov byte [ds:si], 0xFF  
    cmp byte [es:di], 0xFF
    pop ax
    mov byte [ds:si], al     
    pop ax
    mov byte [es:di], al 
    
    je a20_check_exit ; ZF=1 then jmp to the label.
    pop si               
    pop di
    pop es
    pop ds
    popf 
    mov si, MSG_A20_ENB
    call print_string   
    ret 

a20_check_exit:
    pop si               
    pop di
    pop es
    pop ds
    popf 
    mov si, MSG_A20_DIS 
    call print_string

    mov ax, 0x2401  
    int 0x15     
    mov si, MSG_A20_ENB
    call print_string  
    ret

load_kernel:

    mov bx, KERNEL_OFFSET
    mov dh, 17
    mov dl, [BOOT_DRIVE]
    call disk_load
    mov si, KERNEL_IS_LOADED
    call print_string
    ret

switch_to_pm:
    mov si, MSG_SWITCH_PM
    call print_string
    cli
    lgdt [gdt_descriptor]
    mov eax, cr0
    or al, 0x1
    mov cr0, eax
    jmp CODE_SEG:loaded_pm

[BITS 32]
loaded_pm:
    mov ax, DATA_SEG
    mov ds, ax
    mov ss, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ebp, 0x90000
    mov esp, ebp    
    ;call KERNEL_OFFSET
    jmp $

[BITS 16]
gdt_start:
    dq 0x0
gdt_code:
    dw 0xFFFF
    dw 0x0
    db 0x0
    db 10011010b
    db 11001111b
    db 0x0
gdt_data:
    dw 0xFFFF
    dw 0x0
    db 0x0
    db 10010010b
    db 11001111b
    db 0x0
gdt_end:

gdt_descriptor:
    dw gdt_end - gdt_start - 1
    dd gdt_start

CODE_SEG equ gdt_code - gdt_start
DATA_SEG equ gdt_data - gdt_start

disk_load:
    pusha
    push dx
    mov ah, 0x02
    mov al, dh
    mov cl, 2
    mov ch, 0
    mov dh, 0
    int 0x13

    jc disk_error
    pop dx
    cmp al, dh
    jne sectors_error
    popa
    ret

disk_error:
    mov si, DISK_ERROR 
    call print_string
    jmp disk_loop

sectors_error:
    mov si, SECTORS_ERROR
    call print_string

disk_loop:
    jmp $

print_string:
    pusha
    mov ah, 0x0E
    mov bl, 0x0E            
    mov bh, 0             
.loop:
    lodsb
    cmp al, 0
    je .done
    int 0x10
    jmp .loop
.done:
    popa
    ret


MSG_REAL_MODE      db "started in 16-bit real mode.", 13, 10, 0
KERNEL_IS_LOADED   db "kernel is loaded.", 13, 10, 0
MSG_SWITCH_PM      db "im in pm now.", 13, 10, 0
DISK_ERROR         db "disk read error.", 13, 10, 0
SECTORS_ERROR      db "incorrect number of sectors read.", 13, 10, 0
MSG_A20_CHECK_LOAD db "a20 line check loaded.", 13, 10, 0
MSG_A20_DIS        db "a20 line is disabled.", 13, 10, 0
MSG_A20_ENB        db "a20 line is enabled.", 13, 10, 0

.halt:
    hlt
    jmp .halt

BOOT_DRIVE db 0

times 510-($-$$) db 0
dw 0xAA55

