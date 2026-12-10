; badtty - a BIOS that scrolls in the wrong colour, for tests/run.sh
;
; A BIOS's teletype output (INT 10h 0Eh) that has to scroll the screen
; for a line feed fills the new line with an attribute it reads from the
; screen.  IBM's reads the cell at the cursor, and so does DOSBox-X's,
; but not every BIOS does: on real hardware a line feed after ls's green
; names has left the new line, and the prompt after it, green (ls16 #7).
;
; This stays resident and takes that line feed over, as badly as it
; can be done: when the cursor is on the last row of a colour text
; screen, the new line gets the attribute of the first cell of that row
; that differs from the cell at the cursor, if there is one.  So any
; line feed written with a coloured name on the screen's last row shows
; in the colours that follow.  Everything else goes to the BIOS.
;
;   nasm -f bin -o badtty.com badtty.asm

        cpu     8086
        org     100h

start:  jmp     install

old:    dd      0                       ; the BIOS's INT 10h

handler:
        cmp     ax, 0E0Ah               ; teletype output of a line feed
        jne     .chain
        push    ax
        push    bx
        push    cx
        push    dx
        push    si
        push    ds
        push    es
        mov     ax, 40h
        mov     ds, ax
        cmp     byte [49h], 3           ; colour text modes only
        ja      .pass
        mov     bl, [62h]               ; the active page's cursor
        xor     bh, bh
        shl     bx, 1
        mov     dx, [bx+50h]            ; dh its row, dl its column
        mov     al, [84h]               ; rows - 1 (EGA and later)
        or      al, al
        jnz     .rows
        mov     al, 24
.rows:  cmp     dh, al
        jne     .pass
        mov     al, [4Ah]               ; columns
        mov     cl, al
        xor     ch, ch
        mul     dh
        shl     ax, 1
        add     ax, [4Eh]               ; the page's offset
        mov     si, ax                  ; the row's first cell
        mov     bl, dl
        xor     bh, bh
        shl     bx, 1
        mov     ax, 0B800h
        mov     es, ax
        mov     bh, [es:bx+si+1]        ; the attribute at the cursor
.scan:  mov     al, [es:si+1]
        cmp     al, bh
        jne     .fill
        add     si, 2
        loop    .scan
.fill:  mov     bh, al
        mov     dl, [4Ah]               ; scroll up a line: all the
        dec     dl                      ; screen, to row dh, the last
        xor     cx, cx
        mov     ax, 0601h
        pushf
        call    far [cs:old]
        pop     es
        pop     ds
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        iret
.pass:  pop     es
        pop     ds
        pop     si
        pop     dx
        pop     cx
        pop     bx
        pop     ax
.chain: jmp     far [cs:old]

install:
        mov     ax, 3510h
        int     21h
        mov     [old], bx
        mov     [old+2], es
        mov     dx, handler
        mov     ax, 2510h
        int     21h
        mov     dx, install             ; keep all before this
        int     27h
