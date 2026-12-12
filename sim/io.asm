cpu 8086
org 0
bits 16
start:
 cli
 xor ax,ax
 mov ss,ax
 mov sp,0x800
 mov ds,ax
 mov word [9*4],keyboard
 mov word [9*4+2],0xf000
 mov word [8*4],timer
 mov word [8*4+2],0xf000
 mov al,0x99
 out 0x63,al
 xor al,al
 out 0x61,al
 mov al,0x13
 out 0x20,al
 mov al,8
 out 0x21,al
 mov al,1
 out 0x21,al
 mov al,0xfd
 out 0x21,al
 in al,0x21
 cmp al,0xfd
 jne fail
 sti
 mov al,0x11
 out 0x80,al
waitkey:
 hlt
 jmp waitkey
keyboard:
 in al,0x60
 cmp al,0x1e
 jne fail
 mov al,0x80
 out 0x61,al
 mov al,3
 out 0x61,al
 mov al,0xb6
 out 0x43,al
 mov al,20
 out 0x42,al
 xor al,al
 out 0x42,al
 mov al,0x36
 out 0x43,al
 mov al,100
 out 0x40,al
 xor al,al
 out 0x40,al
 mov al,0xfe
 out 0x21,al
 mov al,0x20
 out 0x20,al
 mov al,0x22
 out 0x80,al
 iret
timer:
 mov al,0x33
 out 0x80,al
 hlt
fail:
 mov al,0xee
 out 0x80,al
 hlt
times 65520-($-$$) db 0xff
jmp 0xf000:start
times 65536-($-$$) db 0xff
