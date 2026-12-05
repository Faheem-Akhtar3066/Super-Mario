; ============================================================
; collision.asm  -  Module 10: collision detection (Section 5.6)
; Mario's hitbox is 12 px wide (x+2 .. x+13). y is the FEET row,
; so top = feet - height. Moves one axis at a time.
; ============================================================

; ------------------------------------------------------------
; RectOverlap(x1,y1,w1,h1, x2,y2,w2,h2)   Output: AX = 1 if they overlap
; Inputs : [bp+18]=x1 [bp+16]=y1 [bp+14]=w1 [bp+12]=h1
;          [bp+10]=x2 [bp+8]=y2  [bp+6]=w2  [bp+4]=h2  (all signed)
; ------------------------------------------------------------
RectOverlap:
        push    bp
        mov     bp, sp
        push    bx
        mov     ax, [bp+10]         ; x2 < x1 + w1 ?
        mov     bx, [bp+18]
        add     bx, [bp+14]
        cmp     ax, bx
        jge     .no
        mov     ax, [bp+18]         ; x1 < x2 + w2 ?
        mov     bx, [bp+10]
        add     bx, [bp+6]
        cmp     ax, bx
        jge     .no
        mov     ax, [bp+8]          ; y2 < y1 + h1 ?
        mov     bx, [bp+16]
        add     bx, [bp+12]
        cmp     ax, bx
        jge     .no
        mov     ax, [bp+16]         ; y1 < y2 + h2 ?
        mov     bx, [bp+8]
        add     bx, [bp+4]
        cmp     ax, bx
        jge     .no
        mov     ax, 1
        jmp     .out
.no:    xor     ax, ax
.out:   pop     bx
        pop     bp
        ret     16

; ------------------------------------------------------------
; ProbeColumnSolid(px, top, bottom)   Output: AX = 1 if any solid
; Tests tile at top, bottom and (for tall bodies) the middle.
; Inputs : [bp+8]=px [bp+6]=top [bp+4]=bottom (inclusive rows)
; ------------------------------------------------------------
ProbeColumnSolid:
        push    bp
        mov     bp, sp
        push    word [bp+8]
        push    word [bp+6]
        call    IsSolidAt
        test    ax, ax
        jnz     .out
        push    word [bp+8]
        push    word [bp+4]
        call    IsSolidAt
        test    ax, ax
        jnz     .out
        mov     ax, [bp+4]
        sub     ax, [bp+6]
        cmp     ax, 16
        jle     .none               ; short body: nothing in the middle
        mov     ax, [bp+6]
        add     ax, 16
        push    word [bp+8]
        push    ax
        call    IsSolidAt
        jmp     .out
.none:  xor     ax, ax
.out:   pop     bp
        ret     6

; ------------------------------------------------------------
; MoveMarioX   apply vx, then push Mario out of walls
; ------------------------------------------------------------
MoveMarioX:
        pusha
        push    word mario_x
        push    word mario_xf
        push    word [mario_vx]
        call    AddVelocity
        call    MarioHeight
        mov     bx, [mario_y]
        mov     cx, bx
        dec     cx                  ; CX = bottom row (inclusive)
        sub     bx, ax              ; BX = top
        mov     ax, [mario_vx]
        test    ax, ax
        jz      .done
        js      .moveleft
        mov     ax, [mario_x]       ; moving right: probe right edge
        add     ax, HIT_R
        push    ax
        push    bx
        push    cx
        call    ProbeColumnSolid
        test    ax, ax
        jz      .done
        mov     ax, [mario_x]
        add     ax, HIT_R
        shr     ax, 4               ; wall column
        shl     ax, 4
        sub     ax, HIT_R+1         ; right edge touches wall
        mov     [mario_x], ax
        jmp     .stop
.moveleft:
        mov     ax, [mario_x]
        add     ax, HIT_L
        push    ax
        push    bx
        push    cx
        call    ProbeColumnSolid
        test    ax, ax
        jz      .done
        mov     ax, [mario_x]
        add     ax, HIT_L
        shr     ax, 4
        inc     ax
        shl     ax, 4
        sub     ax, HIT_L
        mov     [mario_x], ax
.stop:  mov     byte [mario_xf], 0
        mov     word [mario_vx], 0
.done:  popa
        ret

; ------------------------------------------------------------
; MoveMarioY   apply vy; land on floors, bump heads on ceilings
; Landing only counts if the feet were above the tile top in the
; previous frame (so falling into a pit never snaps Mario up).
; ------------------------------------------------------------
MoveMarioY:
        pusha
        push    word mario_y
        push    word mario_yf
        push    word [mario_vy]
        call    AddVelocity
        mov     ax, [mario_vy]
        test    ax, ax
        js      .rising
        ; ---- falling or standing: probe just below the feet ----
        mov     byte [on_ground], 0
        mov     bx, [mario_y]       ; feet row
        mov     ax, [mario_x]
        add     ax, HIT_L
        push    ax
        push    bx
        call    IsSolidAt
        test    ax, ax
        jnz     .landing
        mov     ax, [mario_x]
        add     ax, HIT_R
        push    ax
        push    bx
        call    IsSolidAt
        test    ax, ax
        jz      .done
.landing:
        mov     ax, bx
        shr     ax, 4
        shl     ax, 4               ; top of that tile
        cmp     [mario_prev_y], ax
        jg      .done               ; was already below it: no landing
        mov     [mario_y], ax
        mov     byte [mario_yf], 0
        mov     word [mario_vy], 0
        mov     byte [on_ground], 1
        mov     byte [stomp_chain], 0
        jmp     .done
.rising:
        mov     byte [on_ground], 0
        call    MarioHeight
        mov     bx, [mario_y]
        sub     bx, ax              ; BX = top y
        mov     dx, ax              ; DX = height
        mov     ax, [mario_x]
        add     ax, 8
        push    ax
        push    bx
        call    IsSolidAt           ; centre of the head first
        test    ax, ax
        jnz     .bump_c
        mov     ax, [mario_x]
        add     ax, HIT_L
        push    ax
        push    bx
        call    IsSolidAt
        test    ax, ax
        jnz     .bump_l
        mov     ax, [mario_x]
        add     ax, HIT_R
        push    ax
        push    bx
        call    IsSolidAt
        test    ax, ax
        jz      .done
        mov     si, HIT_R
        jmp     .bump
.bump_c:
        mov     si, 8
        jmp     .bump
.bump_l:
        mov     si, HIT_L
.bump:  add     si, [mario_x]       ; SI = x of the tile that was hit
        mov     ax, bx
        shr     ax, 4               ; tile row hit
        mov     di, ax
        inc     ax
        shl     ax, 4
        add     ax, dx              ; feet = tile bottom + height
        mov     [mario_y], ax
        mov     byte [mario_yf], 0
        mov     word [mario_vy], 0
        shr     si, 4               ; tile column
        push    si
        push    di
        call    HitBlock
.done:  popa
        ret

; ------------------------------------------------------------
; CheckFlagPole   Output: AX = points (5000..100) if Mario touches
;                 the pole this frame, else 0.  Sets flag_row.
; ------------------------------------------------------------
CheckFlagPole:
        push    bx
        push    cx
        push    dx
        push    si
        call    MarioHeight
        mov     bx, [mario_y]
        mov     si, bx
        dec     si                  ; bottom pixel row
        sub     bx, ax              ; top
        mov     cx, [mario_x]
        add     cx, 4               ; probe x = x+4
        push    cx
        push    bx
        call    GetTile
        cmp     ax, T_POLE
        je      .hit
        push    cx
        push    si
        call    GetTile
        cmp     ax, T_POLE
        je      .hit
        add     cx, 8               ; probe x = x+12
        push    cx
        push    bx
        call    GetTile
        cmp     ax, T_POLE
        je      .hit
        push    cx
        push    si
        call    GetTile
        cmp     ax, T_POLE
        je      .hit
        xor     ax, ax
        jmp     .out
.hit:   mov     ax, si
        shr     ax, 4               ; map row of the feet
        mov     [flag_row], al
        cmp     ax, 2
        jae     .rowok
        mov     ax, 2
.rowok: cmp     ax, 8
        jbe     .rowok2
        mov     ax, 8
.rowok2:
        sub     ax, 2
        shl     ax, 1
        mov     bx, ax
        mov     ax, [flag_points+bx]
.out:   pop     si
        pop     dx
        pop     cx
        pop     bx
        ret

; ------------------------------------------------------------
; MarioOverlapsEnemy(ptr)   Output: AX = 1 if Mario touches the
; entity record at ptr (mushrooms use the full 16 px width).
; ------------------------------------------------------------
MarioOverlapsEnemy:
        push    bp
        mov     bp, sp
        push    bx
        push    cx
        push    dx
        mov     bx, [bp+4]
        call    MarioHeight
        mov     cx, ax              ; CX = height
        mov     dx, [mario_y]
        sub     dx, ax              ; DX = Mario top
        mov     ax, [mario_x]
        add     ax, HIT_L
        push    ax                  ; x1
        push    dx                  ; y1
        push    word HIT_W          ; w1
        push    cx                  ; h1
        mov     ax, [bx+E_X]
        mov     cx, 12
        cmp     byte [bx+E_TYPE], ET_MUSH
        jne     .small
        mov     cx, 16
        jmp     .go
.small: add     ax, 2
.go:    push    ax                  ; x2
        push    word [bx+E_Y]       ; y2
        push    cx                  ; w2
        push    word 16             ; h2
        call    RectOverlap
        pop     dx
        pop     cx
        pop     bx
        pop     bp
        ret     2

; ------------------------------------------------------------
; StompTest(ptr)   Output: AX = 1 if this contact is a stomp:
; Mario is moving down and last frame his feet were above the
; upper half of the enemy.
; ------------------------------------------------------------
StompTest:
        push    bp
        mov     bp, sp
        push    bx
        mov     bx, [bp+4]
        xor     ax, ax
        cmp     word [mario_vy], 0
        jle     .out                ; not moving down
        mov     bx, [bx+E_Y]
        add     bx, 8
        cmp     [mario_prev_y], bx
        jg      .out
        mov     ax, 1
.out:   pop     bx
        pop     bp
        ret     2
