; FigTroniX XT88 prototype BIOS extension. 16 cylinders, 64 heads, 63 sectors.
cpu 8086
bits 16
%ifndef CYLINDERS
 %define CYLINDERS 16
%endif
%define LAST_CYL (CYLINDERS-1)
%define CAPACITY (CYLINDERS*64*63)
org 0
db 55h,0aah,4
init:
 push ax
 push ds
 xor ax,ax
 mov ds,ax
 mov word [13h*4],handler
 mov [13h*4+2],cs
 mov word [41h*4],params
 mov [41h*4+2],cs
 mov byte [475h],1
%ifdef VGA13
 jmp near video_init
%else
 pop ds
 pop ax
 retf
%endif
params:
 dw CYLINDERS
 db 64
 dw 0,0ffffh
 db 0,8,0,0,0
 dw LAST_CYL
 db 63,0
handler:
 push bp
 mov bp,sp
 push ds
 push si
 push di
 push bx
 push ax
 xor ax,ax
 mov ds,ax
 pop ax
 cld
 cmp dl,80h
 jne bad
 cmp ah,0
 je ok
 cmp ah,0dh
 je ok
 cmp ah,10h
 je ok
 cmp ah,1
 je status
 cmp ah,8
 je geometry
 cmp ah,15h
 je size
 cmp ah,2
 je transfer
 cmp ah,3
 je transfer
 cmp ah,4
 je transfer
bad:
 mov ah,1
 jmp error
status:
 mov ah,[474h]
 or ah,ah
 jnz error
 jmp ok
geometry:
 mov cx,((LAST_CYL & 255)<<8) | ((LAST_CYL>>8)<<6) | 63
 mov dx,3f01h
 jmp ok
size:
 mov cx,CAPACITY >> 16
 mov dx,CAPACITY & 65535
 mov ah,3
 jmp success
transfer:
 test al,al
 jz bad
 push dx
 push cx
 push ax
 mov si,ax
 mov di,bx
 mov bx,dx
 mov dx,301h
 mov al,ch
 out dx,al
 inc dx
 mov al,cl
 out dx,al
 inc dx
 mov al,bh
 out dx,al
 mov bx,si
 xor bh,bh
next:
 mov dx,304h
 mov ax,si
 mov al,ah
 out dx,al
 call wait_ready
 jc failed
 mov ax,si
 cmp ah,4
 je advance
 mov dx,300h
 mov cx,512
 cmp ah,3
 je write
read:
 in al,dx
 stosb
 loop read
 jmp advance
write:
 mov al,[es:di]
 inc di
 out dx,al
 loop write
 mov dx,304h
 mov al,5
 out dx,al
 call wait_ready
 jc failed
advance:
 dec bx
 jz done
 mov dx,304h
 mov al,6
 out dx,al
 jmp next
done:
 pop ax
 pop cx
 pop dx
ok:
 xor ah,ah
success:
 mov byte [474h],0
 and word [bp+6],0fffeh
 jmp finish
failed:
 pop ax
 pop cx
 pop dx
 mov ah,20h
error:
 mov [474h],ah
 or word [bp+6],1
finish:
 pop bx
 pop di
 pop si
 pop ds
 pop bp
 iret
wait_ready:
 xor cx,cx
.poll:
 in al,dx
 cmp al,40h
 je .ok
 test al,1
 jnz .fail
 loop .poll
.fail:
 stc
 ret
.ok:
 clc
 ret
%ifdef VGA13
%include "video13.inc"
%endif
times 2048-($-$$) db 0
