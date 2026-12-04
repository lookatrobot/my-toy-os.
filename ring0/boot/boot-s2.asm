[BITS 16]
[org 0x7e00]

KERNEL_OFFSET equ 0x10000
KERNEL_SECTORS equ 13   
KERNEL_START_SECTOR equ 6
MEMMAP_COUNT   equ 0x9000     
MEMMAP_ENTRIES equ 0x9004

boot_start:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    mov [BOOT_DRIVE], dl

    call load_kernel
    call detect_memory
    call a20_check

    call switch_to_pm
    jmp $

detect_memory:
    pushad
    xor ebx, ebx                ; pehli call ke liye 0
    xor bp, bp                  ; entries ka counter
    mov di, MEMMAP_ENTRIES      ; ES:DI = 0:0x9004 (ES = 0 hona chahiye)

.next:
    mov eax, 0xE820
    mov edx, 0x534D4150         ; 'SMAP'
    mov ecx, 24
    mov dword [es:di + 20], 1   ; ACPI attribute field
    int 0x15
    jc .done                    ; carry = list khatam / unsupported
    cmp eax, 0x534D4150
    jne .done
    jcxz .skip                  ; length 0 wali entry chhor do
    inc bp
    add di, 24
.skip:
    test ebx, ebx               ; ebx = 0 matlab aakhri entry thi
    jnz .next

.done:
    mov [MEMMAP_COUNT], bp
    popad
    ret

a20_check:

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
    ;mov si, MSG_A20_ENB
    ;call print_string   
    ret 

a20_check_exit:
    pop si               
    pop di
    pop es
    pop ds
    popf 
    ;mov si, MSG_A20_DIS 
    ;call print_string
    mov ax, 0x2401  
    int 0x15     
    ;mov si, MSG_A20_ENB
    ;call print_string  
    ret

load_kernel:
    mov ax, KERNEL_OFFSET >> 4  
    mov es, ax
    xor bx, bx
    mov dh, KERNEL_SECTORS
    mov dl, [BOOT_DRIVE]
    call disk_load

    xor ax, ax  
    mov es, ax
    ret

switch_to_pm:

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
    call KERNEL_OFFSET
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
    mov al, dh          ; dh = sectors count
    mov cl, 6           ; start sector 6
    mov ch, 0
    mov dh, 0
    int 0x13

    jc disk_error
    pop dx

    popa
    ret

disk_error:
    jmp disk_loop

disk_loop:
    jmp $



BOOT_DRIVE db 0

times 2048-($-$$) db 0