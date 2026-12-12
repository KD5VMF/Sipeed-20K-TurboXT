; Preserve the CGA BIOS handler in vector 42h.
video_init:
 mov ax,[40h]
 mov [108h],ax
 mov ax,[42h]
 mov [10ah],ax
 mov word [40h],video_service
 mov [42h],cs
 push bx
 push cx
 push dx
 push es
 push di
 push word [449h]
 push word [44bh]
 push word [44dh]
 push word [44fh]
 mov ax,93h
 int 10h
 mov ax,0a000h
 mov es,ax
 xor di,di
 mov cx,32000
 mov ax,0404h
 cld
 rep stosw
 mov dx,3c3h
 xor cx,cx
.wait:
 in al,dx
 test al,2
 jnz .pass
 loop .wait
 mov bl,'!'
 jmp short .restore
.pass:
 mov bl,'+'
.restore:
 xor al,al
 out dx,al
 pop word [44fh]
 pop word [44dh]
 pop word [44bh]
 pop word [449h]
 mov ax,0e56h
 xor bh,bh
 int 10h
 mov al,bl
 mov ah,0eh
 xor bh,bh
 int 10h
 pop di
 pop es
 pop dx
 pop cx
 pop bx
 pop ds
 pop ax
 retf
video_service:
 or ah,ah
 jnz .chain
 push ax
 push dx
 mov dx,3c3h
 and al,7fh
 cmp al,13h
 je .vga
 xor al,al
 out dx,al
 pop dx
 pop ax
.chain:
 int 42h
 iret
.vga:
 mov al,1
 out dx,al
 pop dx
 pop ax
 push es
 push di
 push cx
 push ax
 xor di,di
 mov es,di
 mov byte [es:449h],13h
 mov word [es:44ah],40
 mov word [es:44ch],0fa00h
 mov word [es:44eh],0
 test al,80h
 jnz .keep
 mov ax,0a000h
 mov es,ax
 xor ax,ax
 mov cx,32000
 cld
 rep stosw
.keep:
 pop ax
 pop cx
 pop di
 pop es
 iret
