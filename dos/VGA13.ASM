; 8088 display exerciser. Press a key to return to text.
cpu 8086
bits 16
org 100h
 mov ax,13h
 int 10h
 mov ax,0a000h
 mov es,ax
 xor di,di
 cld
 xor bx,bx
.row:
 mov cx,320
 mov al,bl
.pixel:
 stosb
 inc al
 loop .pixel
 inc bl
 cmp bl,200
 jb .row
 xor di,di
 xor bx,bx
.verify:
 mov cx,320
 mov al,bl
.check:
 scasb
 jne .fail
 inc al
 loop .check
 inc bl
 cmp bl,200
 jb .verify
 xor ah,ah
 int 16h
 mov dx,pass
 jmp short .out
.fail:
 mov dx,fail
.out:
 push dx
 mov ax,3
 int 10h
 pop dx
 mov ah,9
 int 21h
 mov ax,4c00h
 int 21h
pass db "A000 readback OK",13,10,"$"
fail db "A000 readback failed",13,10,"$"
