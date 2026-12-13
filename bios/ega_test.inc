ega_test:
 push bp
 push word [449h]
 push word [44bh]
 push word [44dh]
 push word [44fh]
 push word [462h]
 push word [450h]
 push si
 mov si,.modes
.next:
 mov al,[cs:si]
 xor ah,ah
 int 10h
 mov ax,0a000h
 mov es,ax
 mov dx,3ceh
 mov ax,205h
 out dx,ax
 xor di,di
 mov bx,200
 mov bp,5
 cmp byte [cs:si],0dh
 jne .wide
 mov bp,2
.wide:
 cmp byte [cs:si],10h
 jne .row
 mov bx,350
.row:
 xor al,al
.col:
 mov cx,bp
 rep stosb
 inc al
 cmp al,16
 jb .col
 cmp bp,2
 jne .done
 mov cx,8
 rep stosb
.done:
 dec bx
 jnz .row
 mov ax,5
 out dx,ax
 mov ax,0c0bh
 xor bx,bx
 mov cx,3
 mov dx,7
 int 10h
 mov ah,0dh
 int 10h
 mov bl,12
 cmp al,11
 jne .label
 mov bl,10
.label:
 push si
 mov si,.name
.char:
 mov al,[cs:si]
 inc si
 mov ah,14
 int 10h
 cmp si,.last
 jb .char
 pop si
 mov dx,3dah
 mov cx,600
.wait:
 in al,dx
 test al,8
 jz .wait
.off:
 in al,dx
 test al,8
 jnz .off
 loop .wait
 inc si
 cmp si,.end
 jb .next
 mov dx,3c3h
 xor al,al
 out dx,al
 pop si
 pop word [450h]
 pop word [462h]
 pop word [44fh]
 pop word [44dh]
 pop word [44bh]
 pop word [449h]
 pop bp
 ret
.modes: db 0dh,0eh,10h
.end:
.name: db 'EGA'
.last:
