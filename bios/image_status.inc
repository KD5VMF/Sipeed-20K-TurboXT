; Called once by option ROM initialization. Wait for both FAT copies.
image_check:
 push si
 push di
 push dx
 push cx
 push bx
 mov si,searching
 call image_print
 mov dx,308h
 mov di,64
.again:
 xor cx,cx
.poll:
 in al,dx
 or al,al
 jnz .result
 loop .poll
 dec di
 jnz .again
 mov si,timeoutmsg
 jmp short .show
.result:
 mov si,readymsg
 cmp al,1
 je .show
 mov si,nomsg
 cmp al,2
 je .show
 mov si,fatmsg
 cmp al,3
 je .show
 mov si,geomsg
 cmp al,4
 je .show
 mov si,sdmsg
.show:
 call image_print
 pop bx
 pop cx
 pop dx
 pop di
 pop si
 ret
image_print:
 mov al,[cs:si]
 inc si
 or al,al
 jz .end
 mov ah,0eh
 mov bx,7
 int 10h
 jmp image_print
.end:
 ret
searching db 13,10,'FAT16/32 root: DOS622.IMG ... ',0
readymsg db 'mounted',13,10,0
nomsg db 'not found. Check filename and card format.',13,10,0
fatmsg db 'invalid file chain, size or FAT copies.',13,10,0
geomsg db 'invalid DOS boot record or CHS geometry.',13,10,0
sdmsg db 'SD read error. Check card.',13,10,0
timeoutmsg db 'card timeout.',13,10,0
