#define VGA_MEMORY ((volatile unsigned short *)0xB8000)
#define VGA_WIDTH  80
#define VGA_HEIGHT 25
#define COLOR      0x0E          // yellow on black

static inline void outb(unsigned short port, unsigned char val) {
    __asm__ volatile ("outb %0, %1" : : "a"(val), "Nd"(port));
}

void set_cursor(unsigned short pos) {
    outb(0x3D4, 0x0F);                          // cursor low byte
    outb(0x3D5, (unsigned char)(pos & 0xFF));
    outb(0x3D4, 0x0E);                          // cursor high byte
    outb(0x3D5, (unsigned char)((pos >> 8) & 0xFF));
}

void clear_screen(void) {
    volatile unsigned short *vga = VGA_MEMORY;
    for (int i = 0; i < VGA_WIDTH * VGA_HEIGHT; i++) {
        vga[i] = (COLOR << 8) | ' ';
    }
    set_cursor(0);
}

void print(const char *s, int row, int col) {
    volatile unsigned short *vga = VGA_MEMORY;
    int pos = row * VGA_WIDTH + col;
    int i = 0;
    for (; s[i] != 0; i++) {
        vga[pos + i] = (COLOR << 8) | (unsigned char)s[i];
    }
    set_cursor(pos + i);                        // string ke exactly baad
}

void kmain(void) {
    clear_screen();
    print("cool, im from kernel!", 0, 0);
    print("protected mode, C code running.", 1, 0);
}