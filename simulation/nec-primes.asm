cpu 8086
bits 16
org 0
start: cli
mov al,1
out 80h,al
mov bx,2
xor cx,cx
candidate:
 mov si,2
trial:
 mov ax,si
 mul si
 cmp ax,bx
 ja prime
 mov ax,bx
 xor dx,dx
 div si
 or dx,dx
 jz composite
 inc si
 jmp trial
prime:
 inc cx
composite:
 inc bx
 cmp bx,1000
 jbe candidate
cmp cx,168
je good
xor cx,cx
good:
mov al,cl
out 80h,al
hlt
times 65520-($-$$) db 0xff
jmp 0xf000:start
times 65536-($-$$) db 0xff
