; ============================================================
; render.asm  -  draws one gameplay frame into the frame buffer
; ============================================================

; ------------------------------------------------------------
; DrawWorld   clear, map, entities, effects, Mario, bottom strip, HUD
; (does not present; the caller calls PresentFrame)
; ------------------------------------------------------------
DrawWorld:
        pusha
        call    ClearFrame
        call    DrawScenery
        call    DrawMap
        call    DrawEntities
        call    DrawCastle
        call    DrawEffects
        call    DrawMario
        call    DrawPopups
        push    word 0
        push    word PLAY_H
        push    word SCREEN_W
        push    word SCREEN_H-PLAY_H
        push    word COL_BLACK
        call    FillRect
        call    DrawHud
        popa
        ret

; ------------------------------------------------------------
; DrawMario   pick sprite by form and pose, mirror when facing left,
;             blink while invulnerable
; ------------------------------------------------------------
DrawMario:
        pusha
        cmp     byte [mario_hidden], 0
        jne     .out
        xor     bx, bx
        mov     bl, [pose]
        cmp     byte [pose], 1      ; walking animation: alternate every 4 frames
        jne     .pick
        test    byte [frame_count], 4
        jz      .pick
        xor     bx, bx
.pick:  shl     bx, 1
        xor     dx, dx              ; flags
        mov     si, [mario_sprites+bx]
        mov     cx, 16              ; height
        cmp     byte [form], 0
        je      .flags
        mov     si, [super_sprites+bx]
        mov     cx, 32
        or      dx, SPR_TALL
.flags: cmp     byte [facing], 0
        je      .noflip
        or      dx, SPR_MIRROR
.noflip:
        cmp     word [invuln_timer], 0
        je      .draw
        or      dx, SPR_BLINK
.draw:  mov     ax, [mario_x]
        sub     ax, [camera_x]
        push    ax
        mov     ax, [mario_y]
        sub     ax, cx              ; top = feet - height
        push    ax
        push    si
        push    dx
        call    DrawSprite
.out:   popa
        ret

; ------------------------------------------------------------
; DrawEntities   enemies, shells and mushrooms that are on screen
; ------------------------------------------------------------
DrawEntities:
        pusha
        mov     si, enemy_table
        mov     cx, MAX_ENEMIES
.next:  cmp     byte [si+E_TYPE], ET_NONE
        je      .skip
        cmp     byte [si+E_STATE], ES_WAIT
        je      .skip
        mov     ax, [si+E_X]
        sub     ax, [camera_x]      ; screen x
        cmp     ax, -16
        jle     .skip
        cmp     ax, SCREEN_W
        jge     .skip
        mov     bx, spr_goomba
        xor     dx, dx              ; flags
        cmp     byte [si+E_TYPE], ET_MUSH
        je      .mush
        cmp     byte [si+E_TYPE], ET_KOOPA
        je      .koopa
        cmp     byte [si+E_STATE], ES_FLAT      ; Goomba
        jne     .gwalk
        mov     bx, spr_goomba_flat
        jmp     .draw
.gwalk: test    byte [frame_count], 8           ; walk animation: flip
        jz      .draw
        or      dx, SPR_MIRROR
        jmp     .draw
.koopa: mov     bx, spr_koopa
        cmp     byte [si+E_STATE], ES_WALK
        je      .kface
        mov     bx, spr_shell
        jmp     .draw
.kface: cmp     byte [si+E_DIR], 0              ; art faces left
        jne     .draw
        or      dx, SPR_MIRROR
        jmp     .draw
.mush:  mov     bx, spr_mushroom
.draw:  push    ax
        push    word [si+E_Y]
        push    bx
        push    dx
        call    DrawSprite
.skip:  add     si, E_SIZE
        loop    .next
        popa
        ret

; ------------------------------------------------------------
; DrawEffects   coin pop-up, brick debris, flag pennant
; ------------------------------------------------------------
DrawEffects:
        pusha
        ; flag pennant (just left of the top of the pole)
        mov     ax, FLAG_COL*16-8
        sub     ax, [camera_x]
        push    ax
        push    word 2*16
        push    word spr_pennant
        push    word 0
        call    DrawSprite
        mov     cx, [pop_timer]
        test    cx, cx
        jz      .debris
        mov     ax, POP_FRAMES
        sub     ax, cx
        shl     ax, 1               ; rises 2 px per frame
        mov     bx, [pop_y]
        sub     bx, ax
        mov     ax, [pop_x]
        sub     ax, [camera_x]
        push    ax
        push    bx
        push    word spr_coin
        push    word 0
        call    DrawSprite
.debris:
        mov     cx, [deb_timer]
        test    cx, cx
        jz      .out
        mov     bx, POP_FRAMES
        sub     bx, cx              ; BX = t (frames since break)
        mov     dx, bx
        shr     dx, 1               ; t/2
        mov     si, [deb_x]
        sub     si, [camera_x]
        mov     di, [deb_y]
        ; upper left / upper right / lower left / lower right pieces
        mov     ax, si
        add     ax, 2
        sub     ax, bx
        push    ax
        mov     ax, di
        add     ax, 2
        sub     ax, bx
        push    ax
        push    word 4
        push    word 4
        push    word COL_ORANGE
        call    FillRect
        mov     ax, si
        add     ax, 10
        add     ax, bx
        push    ax
        mov     ax, di
        add     ax, 2
        sub     ax, bx
        push    ax
        push    word 4
        push    word 4
        push    word COL_ORANGE
        call    FillRect
        mov     ax, si
        add     ax, 2
        sub     ax, dx
        push    ax
        mov     ax, di
        add     ax, 10
        add     ax, dx
        push    ax
        push    word 4
        push    word 4
        push    word COL_ORANGE
        call    FillRect
        mov     ax, si
        add     ax, 10
        add     ax, dx
        push    ax
        mov     ax, di
        add     ax, 10
        add     ax, dx
        push    ax
        push    word 4
        push    word 4
        push    word COL_ORANGE
        call    FillRect
.out:   popa
        ret

; ------------------------------------------------------------
; DrawScenery   hills, bushes and clouds from scenery_table.
; Clouds scroll at half the camera speed (depth effect).
; ------------------------------------------------------------
DrawScenery:
        pusha
        mov     si, scenery_table
        mov     cx, SCENERY_COUNT
.next:  xor     ax, ax
        mov     al, [si]
        mov     bx, [si+1]          ; world x
        mov     dx, [si+3]          ; y
        mov     di, [camera_x]
        test    al, al
        jnz     .scroll
        cmp     byte [no_clouds], 0
        jne     .skip               ; title screen: no clouds
        shr     di, 1               ; clouds: half speed
.scroll:
        sub     bx, di              ; screen x
        cmp     bx, -96
        jle     .skip
        cmp     bx, SCREEN_W
        jge     .skip
        push    bx
        push    dx
        cmp     al, 1
        je      .bush
        ja      .hill
        call    DrawCloud
        jmp     .skip
.bush:  call    DrawBush
        jmp     .skip
.hill:  call    DrawHill
.skip:  add     si, 5
        loop    .next
        popa
        ret

%macro RECT 5                       ; x-offset, y-offset, w, h, colour (relative to BX,DX)
        mov     ax, [bp+6]
        add     ax, %1
        push    ax
        mov     ax, [bp+4]
        add     ax, %2
        push    ax
        push    word %3
        push    word %4
        push    word %5
        call    FillRect
%endmacro

; DrawCloud(x, y): white puffs with a grey-blue underside
DrawCloud:
        push    bp
        mov     bp, sp
        push    ax
        RECT    10, 6, 28, 14, COL_WHITE
        RECT    16, 0, 16, 8, COL_WHITE
        RECT    2, 10, 10, 10, COL_WHITE
        RECT    36, 10, 10, 10, COL_WHITE
        RECT    4, 19, 40, 2, COL_CLOUDSH
        pop     ax
        pop     bp
        ret     4

; DrawBush(x, y): green bush sitting on the ground (y = top, 16 high)
DrawBush:
        push    bp
        mov     bp, sp
        push    ax
        RECT    0, 8, 48, 8, COL_LGREEN
        RECT    6, 3, 16, 6, COL_LGREEN
        RECT    22, 0, 20, 9, COL_LGREEN
        RECT    34, 4, 12, 6, COL_LGREEN
        RECT    0, 14, 48, 2, COL_BUSHD
        RECT    8, 10, 4, 2, COL_BUSHD
        RECT    26, 8, 4, 2, COL_BUSHD
        pop     ax
        pop     bp
        ret     4

; DrawHill(x, y): stepped hill with shaded edge and two "eyes" (y = top, 48 high)
DrawHill:
        push    bp
        mov     bp, sp
        push    ax
        RECT    24, 0, 32, 12, COL_HILL
        RECT    16, 12, 48, 12, COL_HILL
        RECT    8, 24, 64, 12, COL_HILL
        RECT    0, 36, 80, 12, COL_HILL
        RECT    52, 0, 4, 12, COL_HILLD
        RECT    60, 12, 4, 12, COL_HILLD
        RECT    68, 24, 4, 12, COL_HILLD
        RECT    76, 36, 4, 12, COL_HILLD
        RECT    32, 14, 4, 8, COL_HILLD
        RECT    44, 14, 4, 8, COL_HILLD
        pop     ax
        pop     bp
        ret     4

; ------------------------------------------------------------
; DrawCastle   small brick castle behind the flag (world x 928..959)
; ------------------------------------------------------------
DrawCastle:
        pusha
        mov     ax, 928
        sub     ax, [camera_x]
        cmp     ax, -40
        jle     .out
        cmp     ax, SCREEN_W
        jge     .out
        mov     bx, ax
        push    bx                  ; castle body
        push    word 128
        push    word 32
        push    word 32
        push    word COL_CASTLE
        call    FillRect
        mov     cx, 3               ; battlements
        mov     di, 0
.merlon:
        mov     ax, bx
        add     ax, di
        push    ax
        push    word 120
        push    word 7
        push    word 8
        push    word COL_CASTLE
        call    FillRect
        add     di, 12
        loop    .merlon
        push    bx                  ; brick course lines
        push    word 136
        push    word 32
        push    word 1
        push    word COL_CASTLED
        call    FillRect
        push    bx
        push    word 148
        push    word 32
        push    word 1
        push    word COL_CASTLED
        call    FillRect
        mov     ax, bx              ; windows
        add     ax, 6
        push    ax
        push    word 130
        push    word 5
        push    word 7
        push    word COL_BLACK
        call    FillRect
        mov     ax, bx
        add     ax, 21
        push    ax
        push    word 130
        push    word 5
        push    word 7
        push    word COL_BLACK
        call    FillRect
        mov     ax, bx              ; door
        add     ax, 11
        push    ax
        push    word 142
        push    word 10
        push    word 18
        push    word COL_BLACK
        call    FillRect
        mov     ax, bx
        add     ax, 13
        push    ax
        push    word 139
        push    word 6
        push    word 3
        push    word COL_BLACK
        call    FillRect
.out:   popa
        ret
