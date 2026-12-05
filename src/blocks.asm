; ============================================================
; blocks.asm  -  Module 12: blocks, coins, power-ups (Section 5.9)
; All changes go to map_work; map_original stays intact.
; ============================================================

; ------------------------------------------------------------
; HitBlock(col, row)   Mario's head hit this tile from below
; Brick: Super breaks it (+50), Small just bumps.  "?" coin: becomes
; an empty block, +200, coins+1.  "?" mushroom: becomes empty and a
; mushroom appears on top.
; Inputs : [bp+6]=tile column [bp+4]=tile row
; ------------------------------------------------------------
HitBlock:
        push    bp
        mov     bp, sp
        pusha
        mov     si, [bp+6]
        shl     si, 4               ; SI = pixel x of the tile
        mov     di, [bp+4]
        shl     di, 4               ; DI = pixel y of the tile
        push    si
        push    di
        call    GetTile
        cmp     ax, T_BRICK
        je      .brick
        cmp     ax, T_QCOIN
        je      .qcoin
        cmp     ax, T_QMUSH
        je      .qmush
        jmp     .out                ; empty or other solid: nothing
.brick: cmp     byte [hp], 2
        jne     .out                ; Small Mario: no effect
        push    si
        push    di
        push    word T_SKY
        call    SetTile
        push    word 50
        call    AddScore
        SOUND   SND_BRICK, 3
        push    si
        mov     ax, di
        sub     ax, 8
        push    ax
        push    word 50
        call    PopupAdd
        mov     [deb_x], si
        mov     [deb_y], di
        mov     word [deb_timer], POP_FRAMES
        jmp     .out
.qcoin: push    si
        push    di
        push    word T_EMPTY
        call    SetTile
        push    word 200
        call    AddScore
        call    AddCoin
        push    si
        mov     ax, di
        sub     ax, 30
        push    ax
        push    word 200
        call    PopupAdd
        mov     [pop_x], si
        mov     ax, di
        sub     ax, 16
        mov     [pop_y], ax
        mov     word [pop_timer], POP_FRAMES
        jmp     .out
.qmush: push    si
        push    di
        push    word T_EMPTY
        call    SetTile
        mov     ax, di
        sub     ax, 16
        push    si
        push    ax
        call    SpawnMushroom
.out:   popa
        pop     bp
        ret     4

; ------------------------------------------------------------
; CollectAt(px, py)   if a free coin tile is here: take it
; (+200, coins+1, tile becomes sky)
; ------------------------------------------------------------
CollectAt:
        push    bp
        mov     bp, sp
        push    ax
        push    word [bp+6]
        push    word [bp+4]
        call    GetTile
        cmp     ax, T_COIN
        jne     .out
        push    word [bp+6]
        push    word [bp+4]
        push    word T_SKY
        call    SetTile
        push    word 200
        call    AddScore
        call    AddCoin
        push    word 200
        call    PopupAtMario
.out:   pop     ax
        pop     bp
        ret     4

; ------------------------------------------------------------
; CollectCoins   probe six points inside Mario's body (frame step 5)
; ------------------------------------------------------------
CollectCoins:
        pusha
        call    MarioHeight
        mov     bx, [mario_y]
        mov     dx, bx
        sub     bx, ax              ; BX = top
        mov     si, ax
        shr     si, 1
        add     si, bx              ; SI = middle y
        sub     dx, 2               ; DX = near the feet
        add     bx, 2               ; BX = near the head
        mov     di, [mario_x]
        add     di, 4               ; left probe x
        mov     cx, 2
.xloop: push    di
        push    bx
        call    CollectAt
        push    di
        push    si
        call    CollectAt
        push    di
        push    dx
        call    CollectAt
        add     di, 7               ; right probe x
        loop    .xloop
        popa
        ret

; ------------------------------------------------------------
; UpdateEffects   advance the coin pop-up and brick debris timers
; ------------------------------------------------------------
UpdateEffects:
        call    UpdatePopups
        cmp     word [pop_timer], 0
        je      .deb
        dec     word [pop_timer]
.deb:   cmp     word [deb_timer], 0
        je      .out
        dec     word [deb_timer]
.out:   ret

; ------------------------------------------------------------
; ClearPopups   Bonus: remove all score pop-ups
; ------------------------------------------------------------
ClearPopups:
        push    ax
        push    cx
        push    di
        push    es
        push    ds
        pop     es
        mov     di, popup_table
        mov     cx, POPUP_SLOTS*4
        xor     ax, ax
        cld
        rep     stosw
        pop     es
        pop     di
        pop     cx
        pop     ax
        ret

; ------------------------------------------------------------
; PopupAdd(x, y, value)   Bonus: show points rising from a world position
; Inputs : [bp+8]=x (world) [bp+6]=y [bp+4]=value (1..9999)
; ------------------------------------------------------------
PopupAdd:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        push    cx
        mov     bx, popup_table
        mov     cx, POPUP_SLOTS
.find:  cmp     word [bx+6], 0
        je      .found
        add     bx, 8
        loop    .find
        jmp     .out                ; all slots busy: drop it
.found: mov     ax, [bp+8]
        mov     [bx], ax
        mov     ax, [bp+6]
        mov     [bx+2], ax
        mov     ax, [bp+4]
        mov     [bx+4], ax
        mov     word [bx+6], POPUP_FRAMES
.out:   pop     cx
        pop     bx
        pop     ax
        pop     bp
        ret     6

; ------------------------------------------------------------
; PopupAtMario(value)   Bonus: pop-up just above Mario's head
; ------------------------------------------------------------
PopupAtMario:
        push    bp
        mov     bp, sp
        push    ax
        call    MarioHeight
        neg     ax
        add     ax, [mario_y]
        sub     ax, 10              ; y above the head
        push    word [mario_x]
        push    ax
        push    word [bp+4]
        call    PopupAdd
        pop     ax
        pop     bp
        ret     2

; ------------------------------------------------------------
; UpdatePopups   rise 1 px per frame and count down
; ------------------------------------------------------------
UpdatePopups:
        push    bx
        push    cx
        mov     bx, popup_table
        mov     cx, POPUP_SLOTS
.next:  cmp     word [bx+6], 0
        je      .skip
        dec     word [bx+6]
        dec     word [bx+2]
.skip:  add     bx, 8
        loop    .next
        pop     cx
        pop     bx
        ret

; ------------------------------------------------------------
; DrawPopups   draw active pop-ups (number of digits fits the value)
; ------------------------------------------------------------
DrawPopups:
        pusha
        mov     si, popup_table
        mov     cx, POPUP_SLOTS
.next:  cmp     word [si+6], 0
        je      .skip
        mov     ax, [si]
        sub     ax, [camera_x]
        cmp     ax, -32
        jle     .skip
        cmp     ax, SCREEN_W
        jge     .skip
        mov     dx, 2
        cmp     word [si+4], 100
        jb      .go
        mov     dx, 3
        cmp     word [si+4], 1000
        jb      .go
        mov     dx, 4
.go:    push    ax
        push    word [si+2]
        push    word [si+4]
        push    dx
        push    word COL_WHITE
        call    DrawNumber
.skip:  add     si, 8
        loop    .next
        popa
        ret
