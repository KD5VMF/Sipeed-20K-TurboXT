cpu 8086
bits 16
org 0
start:
 cli
 mov ax,0x1234
 mov ds,ax
 mov ax,0xffff
 add ax,1
 jnc failed
 jnz failed
 mov word [0x57],0xbeef
 mov bx,[0x57]
 cmp bx,0xbeef
 jne failed
 mov al,0x5a
 out 0x80,al
 in al,0x81
 cmp al,0x42
 jne failed
 mov al,0xa5
 out 0x80,al
 hlt
failed:
 mov al,0xee
 out 0x80,al
 hlt
times 65520-($-$$) db 0xff
jmp 0xf000:start
times 65536-($-$$) db 0xff
