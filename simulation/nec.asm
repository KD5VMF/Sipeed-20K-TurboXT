cpu 186
bits 16
org 0
start:
 cli
 xor ax,ax
 mov ss,ax
 mov sp,08000h
 mov ax,0101h
 aad 10h
 cmp ax,11
 jne fail
 mov al,39
 aam 10h
 cmp ax,0309h
 jne fail
 xor ax,ax
 db 0fh,1dh,0c0h,12 ; SET1 AX,12
 cmp ax,1000h
 jne fail
 db 0fh,1fh,0c0h,12 ; NOT1 AX,12
 or ax,ax
 jnz fail
 mov bx,5555h
 pusha
 xor bx,bx
 popa
 cmp bx,5555h
 jne fail
 push word 1234h
 pop ax
 cmp ax,1234h
 jne fail
 mov al,0a5h
 out 80h,al
 hlt
fail:
 mov al,0eeh
 out 80h,al
 hlt
times 65520-($-$$) db 0xff
jmp 0xf000:start
times 65536-($-$$) db 0xff
