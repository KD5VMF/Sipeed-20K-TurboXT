video_service:
 cmp ah,12h
 jne .set
 cmp bl,10h
 jne .chain
 mov bx,3
 mov cx,9
 iret
.set:
 or ah,ah
 jnz .services
 push ax
 push dx
 mov dx,3c3h
 and al,7fh
 cmp al,13h
 je .vga
 cmp al,0dh
 je .lo
 cmp al,0eh
 je .wide
 cmp al,10h
 je .high
 xor al,al
 out dx,al
 pop dx
 pop ax
.chain:
 int 42h
 iret
.services:
 jmp video_extra
.lo:
 mov al,3
 jmp short .activate
.wide:
 mov al,5
 jmp short .activate
.high:
 mov al,7
 jmp short .activate
.vga:
 mov al,1
.activate:
 out dx,al
 pop dx
 pop ax
 push es
 push di
 push cx
 push ax
 xor di,di
 mov es,di
 mov ah,al
 and al,7fh
 mov [es:449h],al
 mov word [es:44eh],0
 mov byte [es:462h],0
 mov word [es:450h],0
 mov word [es:44ah],40
 mov cx,0fa00h
 cmp al,13h
 je .clear
 mov cx,2000h
 cmp al,0dh
 je .clear
 mov word [es:44ah],80
 mov cx,4000h
 cmp al,0eh
 je .clear
 mov cx,8000h
.clear:
 mov [es:44ch],cx
 test ah,80h
 jnz .keep
 cmp al,13h
 je .half
 mov cx,8000h
 jmp short .fill
.half:
 shr cx,1
.fill:
 mov ax,0a000h
 mov es,ax
 xor ax,ax
 cld
 rep stosw
.keep:
 pop ax
 pop cx
 pop di
 pop es
 iret
video_extra:
 push ds
 push ax
 xor ax,ax
 mov ds,ax
 mov al,[449h]
 cmp al,0dh
 jb .old
 cmp al,10h
 ja .old
 pop ax
 cmp ah,0fh
 je .query
 cmp ah,5
 je .page
 cmp ah,10h
 je .palette
 cmp ah,0ch
 je .pixel
 cmp ah,0dh
 je .pixel
 cmp ah,2
 je .setpos
 cmp ah,3
 je .getpos
 cmp ah,9
 je .glyph
 cmp ah,10
 je .glyph
 cmp ah,14
 je .glyph
 pop ds
 iret
.setpos:
 mov [450h],dx
 pop ds
 iret
.getpos:
 mov dx,[450h]
 mov cx,607h
 pop ds
 iret
.glyph:
 jmp ega_char
.old:
 pop ax
 pop ds
 jmp video_service.chain
.query:
 mov ax,[449h]
 mov bh,[462h]
 pop ds
 iret
.page:
 push ax
 push dx
 mov [462h],al
 xor ah,ah
 mul word [44ch]
 mov [44eh],ax
 mov dx,3d4h
 push ax
 mov al,12
 out dx,ax
 pop ax
 mov ah,al
 mov al,13
 out dx,ax
 pop dx
 pop ax
 pop ds
 iret
.palette:
 pop ds
 jmp ega_palette
.pixel:
 ; Form offset in ES:DI and bit mask in CL
 push es
 push di
 push si
 push bx
 push cx
 push dx
 push ax
 xor ax,ax
 mov al,bh
 mul word [44ch]
 mov di,ax
 pop ax
 pop dx
 push dx
 push ax
 mov ax,[44ah]
 mul dx
 add di,ax
 mov ax,cx
 shr ax,1
 shr ax,1
 shr ax,1
 add di,ax
 and cl,7
 mov al,80h
 shr al,cl
 mov cl,al
 mov ax,0a000h
 mov es,ax
 mov dx,3ceh
 pop ax
 cmp ah,0dh
 je .read
 push ax
 mov ah,cl
 mov al,8
 out dx,ax
 mov ax,205h
 out dx,ax
 pop ax
 push ax
 test al,80h
 jz .write
 mov ax,1803h
 out dx,ax
.write:
 mov al,[es:di]
 pop ax
 push ax
 mov [es:di],al
 mov ax,0ff08h
 out dx,ax
 mov ax,5
 out dx,ax
 mov al,3
 out dx,ax
 pop ax
 jmp short .done
.read:
 mov ah,3
 xor bl,bl
.loop:
 mov al,4
 out dx,ax
 test [es:di],cl
 jz .zero
 stc
.zero:
 rcl bl,1
 dec ah
 jns .loop
 mov ax,4
 out dx,ax
 mov al,bl
 mov ah,0dh
.done:
 pop dx
 pop cx
 pop bx
 pop si
 pop di
 pop es
 pop ds
 iret
ega_palette:
 push ax
 push dx
 push si
 mov si,dx
 push ax
 mov dx,3dah
 in al,dx
 pop ax
 mov dx,3c0h
 cmp al,2
 je .all
 or al,al
 jnz .end
 mov al,bl
 out dx,al
 mov al,bh
 out dx,al
 jmp short .end
.all:
 xor ah,ah
.more:
 mov al,ah
 out dx,al
 mov al,[es:si]
 out dx,al
 inc si
 inc ah
 cmp ah,17
 jb .more
.end:
 mov al,20h
 out dx,al
 pop si
 pop dx
 pop ax
 iret
%include "ega_test.inc"
; Draw BIOS ASCII glyphs from the XT ROM, on the visible page.
ega_char:
 cld
 push ax
 push bx
 push cx
 push dx
 push es
 push di
 push si
 push bp
 mov dx,[450h]
 cmp ah,14
 jne .draw
 cmp al,13
 jne .lf
 xor dl,dl
 jmp .save
.lf:
 cmp al,10
 jne .advance
 inc dh
 jmp .save
.advance:
 mov cx,1
 push dx
 inc dl
 cmp dl,[44ah]
 jb .update
 xor dl,dl
 inc dh
.update:
 mov [450h],dx
 pop dx
.draw:
 jcxz .finish_near
 and ax,127
 shl ax,1
 shl ax,1
 shl ax,1
 add ax,0fa6eh
 mov si,ax
 mov al,8
 cmp byte [449h],10h
 jne .short
 mov al,14
.short:
 mov bh,al
 mul dh
 push dx
 mul word [44ah]
 pop dx
 add ax,[44eh]
 mov di,ax
 xor dh,dh
 add di,dx
 mov ax,0a000h
 mov es,ax
 mov dx,3ceh
 mov ax,0f01h
 out dx,ax
 mov ah,bl
 xor al,al
 out dx,ax
 mov bp,[44ah]
 mov bl,bh
 mov ax,0f000h
 mov ds,ax
 jmp short .row
.finish_near:
 jmp short .finish
.row:
 push cx
 push di
 mov ah,[si]
 mov al,8
 out dx,ax
 xor al,al
.next:
 mov al,[es:di]
 stosb
 loop .next
 pop di
 pop cx
 add di,bp
 cmp bl,8
 je .inc
 test bh,1
 jz .stay
.inc:
 inc si
.stay:
 dec bh
 jnz .row
 mov ax,0ff08h
 out dx,ax
 mov ax,1
 out dx,ax
 dec ax
 out dx,ax
 jmp short .finish
.save:
 mov [450h],dx
.finish:
 pop bp
 pop si
 pop di
 pop es
 pop dx
 pop cx
 pop bx
 pop ax
 pop ds
 iret
ega_banner db 13,10,'FigTroniX EGA   256 KB DDR3   16 colors   640x350',0
