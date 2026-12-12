cpu 8086
bits 16
org 100h
; Count primes from 2 through 1000 by trial division.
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
 mov dx,passmsg
 cmp cx,168
 je show
 mov dx,failmsg
show:
 mov ah,9
 int 21h
 mov ax,4c00h
 cmp dx,passmsg
 je done
 inc al
done:
 int 21h
passmsg db '168 primes through 1000: PASS',13,10,'$'
failmsg db 'Prime count failed',13,10,'$'
