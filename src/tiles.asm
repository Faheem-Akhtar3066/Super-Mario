; ============================================================
; tiles.asm  -  Module 3: level map and tile drawing
; The level is 60 x 12 bytes (tile codes, Appendix A.2).
; map_original is never changed; map_work is the live copy.
; ============================================================

; ------------------------------------------------------------
; LoadLevel   translate level_text letters into tile codes
;             (map_original), then copy to map_work
; ------------------------------------------------------------
LoadLevel:
        push    word level_charmap
        push    word LEVEL_CHARS
        call    BuildXlat
        push    word level_text
        push    word map_original
        push    word LEVEL_BYTES
        call    TranslateBlock
        call    ResetMap
        ret

; ------------------------------------------------------------
; ResetMap   map_work := map_original  (one REP MOVSB)
; ------------------------------------------------------------
ResetMap:
        push    cx
        push    si
        push    di
        push    es
        push    ds
        pop     es
        mov     si, map_original
        mov     di, map_work
        mov     cx, LEVEL_BYTES
        cld
        rep     movsb
        pop     es
        pop     di
        pop     si
        pop     cx
        ret

; ------------------------------------------------------------
; GetTile(px, py)   pixel position -> tile code
; Inputs : [bp+6]=px [bp+4]=py (signed pixels)
; Output : AX = tile code (0 = sky for anything outside the map)
; Changes: AX only.  index = row*60 + col, row*60 = row*64 - row*4
; ------------------------------------------------------------
GetTile:
        push    bp
        mov     bp, sp
        push    bx
        push    dx
        mov     ax, [bp+6]
        mov     bx, [bp+4]
        cmp     ax, LEVEL_W_PX      ; unsigned: negatives rejected too
        jae     .none
        cmp     bx, PLAY_H
        jae     .none
        shr     ax, 4               ; column
        shr     bx, 4               ; row
        mov     dx, bx
        shl     dx, 6
        shl     bx, 2
        sub     dx, bx
        add     dx, ax
        mov     bx, dx
        mov     al, [map_work+bx]
        xor     ah, ah
        jmp     .out
.none:  xor     ax, ax
.out:   pop     dx
        pop     bx
        pop     bp
        ret     4

; ------------------------------------------------------------
; SetTile(px, py, code)   write a tile code into map_work
; Inputs : [bp+8]=px [bp+6]=py [bp+4]=code      Output: none
; ------------------------------------------------------------
SetTile:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    dx
        mov     ax, [bp+8]
        mov     bx, [bp+6]
        cmp     ax, LEVEL_W_PX
        jae     .done
        cmp     bx, PLAY_H
        jae     .done
        shr     ax, 4
        shr     bx, 4
        mov     dx, bx
        shl     dx, 6
        shl     bx, 2
        sub     dx, bx
        add     dx, ax
        mov     bx, dx
        mov     al, [bp+4]
        mov     [map_work+bx], al
.done:  pop     dx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; ------------------------------------------------------------
; IsSolidAt(px, py)   Output: AX = 1 if the tile there is solid
; Inputs : [bp+6]=px [bp+4]=py.  Solid tiles are codes 1..10.
; ------------------------------------------------------------
IsSolidAt:
        push    bp
        mov     bp, sp
        push    word [bp+6]
        push    word [bp+4]
        call    GetTile
        cmp     ax, T_GROUND
        jb      .no
        cmp     ax, T_STAIR
        ja      .no
        mov     ax, 1
        pop     bp
        ret     4
.no:    xor     ax, ax
        pop     bp
        ret     4

; ------------------------------------------------------------
; DrawMap   draw the visible 21 columns of rows 1..11 from camera_x
; First column = camera_x >> 4, pixel offset = camera_x & 15.
; Sky tiles are skipped (the frame was cleared to sky).
; ------------------------------------------------------------
DrawMap:
        pusha
        mov     ax, [camera_x]
        shr     ax, 4
        mov     [dm_first], ax
        mov     ax, [camera_x]
        and     ax, 15
        mov     [dm_off], ax
        mov     si, 1               ; row
.row:   xor     di, di              ; screen column
.col:   mov     bx, [dm_first]
        add     bx, di
        cmp     bx, LEVEL_COLS
        jae     .next
        mov     ax, si
        mov     cx, LEVEL_COLS
        mul     cx
        add     ax, bx
        mov     bx, ax
        mov     al, [map_work+bx]
        test    al, al
        jz      .next
        xor     ah, ah
        mov     bx, ax              ; tile code
        mov     ax, di
        shl     ax, 4
        sub     ax, [dm_off]
        push    ax                  ; x
        mov     ax, si
        shl     ax, 4
        push    ax                  ; y
        shl     bx, 1
        push    word [tile_sprite_table+bx]
        shr     bx, 1
        xor     ax, ax
        mov     al, [tile_flags+bx]
        push    ax
        call    DrawSprite
.next:  inc     di
        cmp     di, 21
        jb      .col
        inc     si
        cmp     si, LEVEL_ROWS
        jb      .row
        popa
        ret
