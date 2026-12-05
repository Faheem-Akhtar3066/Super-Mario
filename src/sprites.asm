; ============================================================
; sprites.asm  -  Module 4: sprites
; Art is stored as readable letters (sprite_data.inc). SpritesInit
; converts every letter to its palette index in place with XLAT.
; Colour index 0 is transparent.
; ============================================================

; ------------------------------------------------------------
; BuildXlat(pairs, count)   build xlat_table from (char,value) pairs
; Inputs : [bp+6]=address of pairs  [bp+4]=number of pairs
; Output : none      Changes: none
; ------------------------------------------------------------
BuildXlat:
        push    bp
        mov     bp, sp
        pusha
        push    es
        push    ds
        pop     es
        mov     di, xlat_table
        xor     al, al
        mov     cx, 256
        cld
        rep     stosb               ; unknown letters -> 0
        mov     si, [bp+6]
        mov     cx, [bp+4]
.pair:  xor     bx, bx
        mov     bl, [si]
        mov     al, [si+1]
        mov     [xlat_table+bx], al
        add     si, 2
        loop    .pair
        pop     es
        popa
        pop     bp
        ret     4

; ------------------------------------------------------------
; TranslateBlock(src, dst, length)   dst[i] = xlat_table[src[i]]
; Inputs : [bp+8]=src [bp+6]=dst [bp+4]=length (bytes)
; Output : none      Changes: none
; ------------------------------------------------------------
TranslateBlock:
        push    bp
        mov     bp, sp
        pusha
        push    es
        push    ds
        pop     es
        mov     si, [bp+8]
        mov     di, [bp+6]
        mov     cx, [bp+4]
        mov     bx, xlat_table
        cld
.byte:  lodsb
        xlat
        stosb
        loop    .byte
        pop     es
        popa
        pop     bp
        ret     6

; ------------------------------------------------------------
; SpritesInit   convert all sprite art letters to palette indices
; ------------------------------------------------------------
SpritesInit:
        push    word sprite_charmap
        push    word SPR_CHARS
        call    BuildXlat
        push    word sprite_data_begin
        push    word sprite_data_begin
        push    word sprite_data_end-sprite_data_begin
        call    TranslateBlock
        ret

; ------------------------------------------------------------
; DrawSprite(x, y, address, flags)
; Inputs : [bp+10]=x (signed) [bp+8]=y (signed) [bp+6]=bitmap address
;          [bp+4]=flags: SPR_MIRROR, SPR_TALL (16x32), SPR_BLINK
;          (skip on odd frames), SPR_OPAQUE (no transparent pixels)
; Output : none      Changes: none
; Fast path (on-screen, not mirrored) has no clipping; the general
; path clips every edge so memory is never corrupted.
; ------------------------------------------------------------
DrawSprite:
        push    bp
        mov     bp, sp
        pusha
        push    es

        test    byte [bp+4], SPR_BLINK
        jz      .noblink
        test    byte [frame_count], 1
        jnz     .done
.noblink:
        mov     es, [draw_segment]
        mov     si, [bp+6]
        mov     dx, 16
        test    byte [bp+4], SPR_TALL
        jz      .h16
        mov     dx, 32
.h16:   cld
        test    byte [bp+4], SPR_MIRROR
        jnz     .general
        mov     bx, [bp+10]
        cmp     bx, SCREEN_W-16
        ja      .general            ; unsigned: negative x also lands here
        mov     cx, [bp+8]
        cmp     cx, SCREEN_H
        jae     .general
        mov     ax, cx
        add     ax, dx
        cmp     ax, SCREEN_H
        ja      .general

        mov     di, cx              ; ---- fast path ----
        shl     di, 8
        shl     cx, 6
        add     di, cx
        add     di, bx
        test    byte [bp+4], SPR_OPAQUE
        jnz     .fopaque
.frow:  mov     cx, 16
.fpix:  lodsb
        test    al, al
        jz      .fskip
        mov     [es:di], al
.fskip: inc     di
        loop    .fpix
        add     di, SCREEN_W-16
        dec     dx
        jnz     .frow
        jmp     .done
.fopaque:
        mov     cx, 8
        rep     movsw
        add     di, SCREEN_W-16
        dec     dx
        jnz     .fopaque
        jmp     .done

.general:                           ; ---- clipped path ----
        mov     ax, [bp+10]         ; x
        xor     bx, bx              ; first visible column c0
        test    ax, ax
        jns     .c0ok
        mov     bx, ax
        neg     bx
.c0ok:  mov     cx, 16              ; end column c1 (exclusive)
        mov     di, SCREEN_W
        sub     di, ax
        cmp     di, cx
        jge     .c1ok
        mov     cx, di
.c1ok:  test    cx, cx
        jns     .c1pos
        xor     cx, cx
.c1pos: mov     [spr_c0], bx
        mov     [spr_c1], cx
.grow:  mov     ax, [bp+8]          ; current y
        cmp     ax, SCREEN_H
        jae     .gnext              ; row off-screen (also negative)
        mov     di, ax
        shl     di, 8
        shl     ax, 6
        add     di, ax
        add     di, [bp+10]         ; row base + x
        mov     cx, [spr_c0]
.gpix:  cmp     cx, [spr_c1]
        jae     .gnext
        mov     bx, cx
        test    byte [bp+4], SPR_MIRROR
        jz      .nomir
        mov     bx, 15
        sub     bx, cx
.nomir: mov     al, [si+bx]
        test    al, al
        jz      .gskip
        mov     bx, cx
        add     bx, di
        mov     [es:bx], al
.gskip: inc     cx
        jmp     .gpix
.gnext: add     si, 16
        inc     word [bp+8]
        dec     dx
        jnz     .grow
.done:
        pop     es
        popa
        pop     bp
        ret     8
