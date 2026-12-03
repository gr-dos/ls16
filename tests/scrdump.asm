; scrdump - write the text screen to standard output, for tests/run.sh
;
; Writes each row of the current text screen (the BIOS's column count,
; 0040:004A, and row count, 0040:0084 plus 1, or 25 if that is 0) as a
; line, without trailing spaces, ending in CR LF.  Video memory is at
; B000h for a monochrome adapter (CRTC port 3B4h at 0040:0063), else
; B800h, page 0.  With standard output redirected to a file, this shows
; what a program wrote to the console before it, such as ls's default
; multi-column output.
;
; With an argument it shows or sets the cells' attributes instead:
;
;   scrdump a   each cell as the hex digit of its foreground colour (the
;               attribute's low four bits); of the cells at the end of a
;               row that are all the same, only one is shown
;   scrdump b   the same for its background (the high four bits)
;   scrdump f   writes nothing: clears the screen to yellow on blue
;               (attribute 1Eh) and homes the cursor
;
;   nasm -f bin -o scrdump.com scrdump.asm

        cpu     8086
        org     100h

start:
        mov     si, 81h                 ; the first letter of the argument
.arg:   lodsb
        cmp     al, ' '
        je      .arg
        mov     [what], al

        mov     ax, 40h
        mov     es, ax
        mov     cx, [es:4Ah]            ; columns
        mov     [cols], cx
        mov     al, [es:84h]            ; rows - 1 (EGA and later)
        xor     ah, ah
        inc     ax
        cmp     ax, 1
        jne     .rows
        mov     ax, 25
.rows:  mov     [rows], ax

        cmp     byte [what], 'f'
        jne     .dump
        mov     dh, al                  ; clear: rows - 1, columns - 1
        dec     dh
        mov     dl, cl
        dec     dl
        xor     cx, cx
        mov     bh, 1Eh
        mov     ax, 0600h
        int     10h
        xor     dx, dx                  ; and home
        mov     bh, [es:62h]
        mov     ah, 2
        int     10h
        jmp     .exit

.dump:  mov     ax, 0B800h
        cmp     word [es:63h], 3B4h
        jne     .seg
        mov     ax, 0B000h
.seg:   mov     es, ax
        xor     si, si                  ; offset of the row in video memory

.row:   mov     cx, [cols]
        mov     di, line
        push    si
.copy:  mov     ax, [es:si]             ; al the character, ah its attribute
        cmp     byte [what], 'a'
        je      .fg
        cmp     byte [what], 'b'
        jne     .put
        shr     ah, 1
        shr     ah, 1
        shr     ah, 1
        shr     ah, 1
.fg:    mov     al, ah
        and     al, 0Fh
        add     al, '0'
        cmp     al, '9'
        jbe     .put
        add     al, 'A' - '9' - 1
.put:   mov     [di], al
        inc     di
        add     si, 2
        loop    .copy
        pop     si
        mov     bl, ' '                 ; what to trim
        cmp     byte [what], 'a'
        jb      .trim
        mov     bl, [di-1]
.trim:  cmp     di, line
        je      .eol
        cmp     [di-1], bl
        jne     .eol
        dec     di
        jmp     .trim
.eol:   cmp     byte [what], 'a'        ; attributes: one of the trimmed
        jb      .crlf                   ; cells stays, to show the row's
        mov     [di], bl                ; last colour
        inc     di
.crlf:  mov     word [di], 0A0Dh
        add     di, 2
        mov     cx, di
        sub     cx, line
        mov     dx, line
        mov     bx, 1
        mov     ah, 40h
        int     21h
        mov     ax, [cols]
        shl     ax, 1
        add     si, ax
        dec     word [rows]
        jnz     .row

.exit:  mov     ax, 4C00h
        int     21h

what:   db      0
cols:   dw      0
rows:   dw      0
line:   times   260 db 0
