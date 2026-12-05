; ============================================================
; video.asm  -  Module 2: video mode, palette, pixels, rectangles, text
; Calling convention (whole project):
;   * arguments are PUSHed left-to-right (first argument first)
;   * callee builds a BP frame and cleans the stack with RET n
;   * callee preserves every register it does not return
; All drawing goes to the segment held in draw_segment.
; ============================================================

; ------------------------------------------------------------
; SetVideoMode(mode)   INT 10h AH=00h
; Input : [bp+4] = mode        Output: none     Changes: none
; ------------------------------------------------------------
SetVideoMode:
        push    bp
        mov     bp, sp
        push    ax
        mov     ax, [bp+4]
        int     10h
        pop     ax
        pop     bp
        ret     2

; ------------------------------------------------------------
; LoadPalette(table, count)   INT 10h AX=1012h (set DAC block)
; Inputs : [bp+6] = table address (count RGB triples, 6-bit)
;          [bp+4] = number of colours, loaded from register 0
; Output : none        Changes: none
; ------------------------------------------------------------
LoadPalette:
        push    bp
        mov     bp, sp
        pusha
        push    es
        push    ds
        pop     es                  ; ES:DX -> table
        mov     dx, [bp+6]
        mov     cx, [bp+4]
        xor     bx, bx
        mov     ax, 1012h
        int     10h
        pop     es
        popa
        pop     bp
        ret     4

; ------------------------------------------------------------
; GetFont   INT 10h AX=1130h BH=03h -> ES:BP = 8x8 ROM font
; Input/Output: none (stores pointer in font_seg / font_off)
; ------------------------------------------------------------
GetFont:
        pusha
        push    es
        mov     ax, 1130h
        mov     bh, 3
        int     10h
        mov     [font_off], bp
        mov     [font_seg], es
        pop     es
        popa
        ret

; ------------------------------------------------------------
; PutPixel(x, y, colour)
; Inputs : [bp+8]=x [bp+6]=y [bp+4]=colour    Output: none
; Changes: none.  Off-screen points are ignored.
; offset = y*320 + x = (y<<8) + (y<<6) + x
; ------------------------------------------------------------
PutPixel:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    di
        push    es

        mov     ax, [bp+8]
        cmp     ax, SCREEN_W        ; unsigned: also rejects negatives
        jae     .done
        mov     bx, [bp+6]
        cmp     bx, SCREEN_H
        jae     .done
        mov     di, bx
        shl     di, 8
        shl     bx, 6
        add     di, bx
        add     di, ax
        mov     es, [draw_segment]
        mov     al, [bp+4]
        mov     [es:di], al
.done:
        pop     es
        pop     di
        pop     bx
        pop     ax
        pop     bp
        ret     6

; ------------------------------------------------------------
; FillRect(x, y, w, h, colour)
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=w [bp+6]=h [bp+4]=colour
; Output : none     Changes: none.  Clipped to the screen; one
;          REP STOSB per row.
; ------------------------------------------------------------
FillRect:
        push    bp
        mov     bp, sp
        pusha
        push    es

        mov     ax, [bp+12]         ; x
        mov     bx, [bp+8]
        add     bx, ax              ; BX = x2 (exclusive)
        test    ax, ax
        jns     .x1ok
        xor     ax, ax
.x1ok:  cmp     bx, SCREEN_W
        jle     .x2ok
        mov     bx, SCREEN_W
.x2ok:  sub     bx, ax              ; BX = visible width
        jle     .done
        mov     dx, [bp+10]         ; y
        mov     si, [bp+6]
        add     si, dx              ; SI = y2 (exclusive)
        test    dx, dx
        jns     .y1ok
        xor     dx, dx
.y1ok:  cmp     si, SCREEN_H
        jle     .y2ok
        mov     si, SCREEN_H
.y2ok:  sub     si, dx              ; SI = visible rows
        jle     .done
        mov     di, dx
        shl     di, 8
        shl     dx, 6
        add     di, dx
        add     di, ax              ; DI = start offset
        mov     es, [draw_segment]
        mov     al, [bp+4]
        cld
.row:   mov     cx, bx
        push    di
        rep     stosb
        pop     di
        add     di, SCREEN_W
        dec     si
        jnz     .row
.done:
        pop     es
        popa
        pop     bp
        ret     10

; ------------------------------------------------------------
; DrawChar(x, y, ch, colour, scale)   8x8 ROM font, scaled
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=ch (0..127) [bp+6]=colour
;          [bp+4]=scale (1, 2, 3...)      Output: none  Changes: none
; ------------------------------------------------------------
DrawChar:
        push    bp
        mov     bp, sp
        pusha
        push    es
        mov     bx, [bp+8]
        shl     bx, 3
        add     bx, [font_off]      ; BX -> glyph (8 bytes)
        cmp     word [bp+4], 1
        jne     .scaled
        mov     ax, [bp+12]         ; fast path: scale 1, fully on screen
        cmp     ax, SCREEN_W-8
        ja      .scaled
        mov     ax, [bp+10]
        cmp     ax, SCREEN_H-8
        ja      .scaled
        mov     di, ax
        shl     di, 8
        shl     ax, 6
        add     di, ax
        add     di, [bp+12]         ; DI = y*320 + x
        mov     es, [draw_segment]
        mov     dh, [bp+6]          ; colour
        mov     si, bx
        mov     ax, [font_seg]
        push    ds
        mov     ds, ax              ; DS:SI -> glyph
        mov     cx, 8
        cld
.frow:  lodsb
        mov     bl, 8
.fbit:  shl     al, 1
        jnc     .fskip
        mov     [es:di], dh
.fskip: inc     di
        dec     bl
        jnz     .fbit
        add     di, SCREEN_W-8
        loop    .frow
        pop     ds
        pop     es
        popa
        pop     bp
        ret     10
.scaled:
        mov     es, [font_seg]
        mov     si, [bp+10]         ; SI = current y
        mov     cx, 8               ; rows
.row:   mov     dl, [es:bx]
        inc     bx
        mov     di, [bp+12]         ; DI = current x
        mov     dh, 8
.col:   test    dl, 80h
        jz      .skip
        push    di
        push    si
        push    word [bp+4]
        push    word [bp+4]
        push    word [bp+6]
        call    FillRect
.skip:  add     di, [bp+4]
        shl     dl, 1
        dec     dh
        jnz     .col
        add     si, [bp+4]
        loop    .row
        pop     es
        popa
        pop     bp
        ret     10

; ------------------------------------------------------------
; DrawText(x, y, string, colour, scale)   zero-terminated string
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=string [bp+6]=colour [bp+4]=scale
; Output : none     Changes: none
; ------------------------------------------------------------
DrawText:
        push    bp
        mov     bp, sp
        pusha
        mov     si, [bp+8]
        mov     di, [bp+12]
        mov     bx, [bp+4]
        shl     bx, 3               ; advance per character
.next:  xor     ax, ax
        mov     al, [si]
        inc     si
        test    al, al
        jz      .done
        push    di
        push    word [bp+10]
        push    ax
        push    word [bp+6]
        push    word [bp+4]
        call    DrawChar
        add     di, bx
        jmp     .next
.done:  popa
        pop     bp
        ret     10

; ------------------------------------------------------------
; DrawNumber(x, y, value, digits, colour)   zero-padded decimal
; Inputs : [bp+12]=x [bp+10]=y [bp+8]=value (unsigned 16-bit)
;          [bp+6]=digits [bp+4]=colour    Output: none  Changes: none
; Repeated division by 10; remainders pushed then popped.
; ------------------------------------------------------------
DrawNumber:
        push    bp
        mov     bp, sp
        pusha
        mov     ax, [bp+8]
        mov     cx, [bp+6]
        mov     bx, 10
.div:   xor     dx, dx
        div     bx
        push    dx
        loop    .div
        mov     cx, [bp+6]
        mov     si, [bp+12]
.out:   pop     ax
        add     al, '0'
        xor     ah, ah
        push    si
        push    word [bp+10]
        push    ax
        push    word [bp+4]
        push    word 1
        call    DrawChar
        add     si, 8
        loop    .out
        popa
        pop     bp
        ret     10

; ------------------------------------------------------------
; DrawNumber32(x, y, lo, hi, digits, colour)   32-bit decimal
; Inputs : [bp+14]=x [bp+12]=y [bp+10]=low word [bp+8]=high word
;          [bp+6]=digits [bp+4]=colour    Output: none  Changes: none
; 32-bit / 10 done as two 16-bit DIVs (high word first).
; ------------------------------------------------------------
DrawNumber32:
        push    bp
        mov     bp, sp
        pusha
        mov     di, [bp+10]         ; low word
        mov     si, [bp+8]          ; high word
        mov     cx, [bp+6]
        mov     bx, 10
.div:   mov     ax, si
        xor     dx, dx
        div     bx
        mov     si, ax              ; new high word
        mov     ax, di
        div     bx                  ; DX:AX / 10 (DX = old remainder)
        mov     di, ax              ; new low word
        push    dx                  ; digit
        loop    .div
        mov     cx, [bp+6]
        mov     si, [bp+14]
.out:   pop     ax
        add     al, '0'
        xor     ah, ah
        push    si
        push    word [bp+12]
        push    ax
        push    word [bp+4]
        push    word 1
        call    DrawChar
        add     si, 8
        loop    .out
        popa
        pop     bp
        ret     12

; ------------------------------------------------------------
; TestScreen   (Module 2 test) 16 colour swatches + clipping tests
; Input/Output: none      Changes: none
; ------------------------------------------------------------
TestScreen:
        pusha
        xor     ax, ax              ; swatch x
        xor     cx, cx              ; colour
.swatch:
        push    ax
        push    word 20
        push    word 20
        push    word 40
        push    cx
        call    FillRect
        add     ax, 20
        inc     cx
        cmp     cx, 16
        jb      .swatch
        push    word 0              ; sky band
        push    word 80
        push    word SCREEN_W
        push    word 60
        push    word COL_SKY
        call    FillRect
        push    word 300            ; runs off the right edge
        push    word 90
        push    word 60
        push    word 20
        push    word COL_YELLOW
        call    FillRect
        push    word 0FFF0h         ; x = -16: runs off the left edge
        push    word 120
        push    word 40
        push    word 20
        push    word COL_LRED
        call    FillRect
        push    word 8
        push    word 160
        push    word str_testlabel
        push    word COL_WHITE
        push    word 1
        call    DrawText
        popa
        ret
