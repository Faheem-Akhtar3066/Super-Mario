; ============================================================
; enemies.asm  -  Module 11: enemies, shells and mushrooms (Section 5.5)
; Table of MAX_ENEMIES fixed-size records (see constants.inc E_*).
; Slots hold Goombas, Koopas/shells and mushrooms.
; ============================================================

; ------------------------------------------------------------
; ResetEnemies   enemy_table := enemy_init  (one block move)
; ------------------------------------------------------------
ResetEnemies:
        push    cx
        push    si
        push    di
        push    es
        push    ds
        pop     es
        mov     si, enemy_init
        mov     di, enemy_table
        mov     cx, MAX_ENEMIES*E_SIZE
        cld
        rep     movsb
        pop     es
        pop     di
        pop     si
        pop     cx
        ret

; ------------------------------------------------------------
; TurnAround(ptr)   reverse horizontal direction of a record
; ------------------------------------------------------------
TurnAround:
        push    bp
        mov     bp, sp
        push    bx
        mov     bx, [bp+4]
        neg     word [bx+E_VX]
        xor     byte [bx+E_DIR], 1
        mov     byte [bx+E_GRACE], 4        ; turn cooldown
        pop     bx
        pop     bp
        ret     2

; ------------------------------------------------------------
; UpdateEnemies   move every active record (frame step 4)
; ------------------------------------------------------------
UpdateEnemies:
        pusha
        mov     si, enemy_table
        mov     cx, MAX_ENEMIES
.next:  cmp     byte [si+E_TYPE], ET_NONE
        je      .skip
        push    si
        call    UpdateOneEnemy
.skip:  add     si, E_SIZE
        loop    .next
        call    ResolveEnemyPairs
        popa
        ret

; ------------------------------------------------------------
; UpdateOneEnemy(ptr)
; Wake when within one tile of the screen, remove when far left or
; below the map, walk, turn at walls (Koopa also at platform
; edges), apply gravity and land on solid tiles.
; ------------------------------------------------------------
UpdateOneEnemy:
        push    bp
        mov     bp, sp
        pusha
        mov     bx, [bp+4]
        cmp     byte [bx+E_STATE], ES_WAIT
        jne     .active
        mov     ax, [bx+E_X]
        sub     ax, [camera_x]
        cmp     ax, SCREEN_W+16
        jge     .done               ; still waiting off-screen
        mov     byte [bx+E_STATE], ES_WALK
        mov     byte [bx+E_DIR], 1
        mov     word [bx+E_VX], -GOOMBA_SPEED
        cmp     byte [bx+E_TYPE], ET_KOOPA
        jne     .done
        mov     word [bx+E_VX], -KOOPA_SPEED
        jmp     .done
.active:
        mov     ax, [bx+E_X]
        sub     ax, [camera_x]
        cmp     ax, -32
        jl      .remove             ; left behind
        cmp     word [bx+E_Y], PLAY_H
        jge     .remove             ; fell below the map
        cmp     byte [bx+E_STATE], ES_FLAT
        jne     .notflat
        dec     word [bx+E_TIMER]
        jnz     .done
        jmp     .remove
.notflat:
        cmp     byte [bx+E_GRACE], 0
        je      .nograce
        dec     byte [bx+E_GRACE]
.nograce:
        ; ---------- horizontal movement ----------
        mov     ax, [bx+E_VX]
        test    ax, ax
        jz      .vertical
        mov     si, [bx+E_X]        ; remember old position for undo
        xor     ax, ax
        mov     al, [bx+E_XF]
        mov     di, ax
        lea     ax, [bx+E_X]
        push    ax
        lea     ax, [bx+E_XF]
        push    ax
        push    word [bx+E_VX]
        call    AddVelocity
        mov     ax, [bx+E_X]        ; leading-edge probe x
        cmp     word [bx+E_VX], 0
        jg      .lead_r
        jmp     .lead_ok
.lead_r:
        add     ax, 15
.lead_ok:
        mov     cx, ax
        mov     dx, [bx+E_Y]
        add     dx, 3
        push    cx
        push    dx
        call    IsSolidAt
        test    ax, ax
        jnz     .blocked
        add     dx, 10
        push    cx
        push    dx
        call    IsSolidAt
        test    ax, ax
        jnz     .blocked
        ; Koopa walking: turn at platform edges
        cmp     byte [bx+E_TYPE], ET_KOOPA
        jne     .vertical
        cmp     byte [bx+E_STATE], ES_WALK
        jne     .vertical
        mov     ax, [bx+E_X]
        add     ax, 8
        mov     dx, [bx+E_Y]
        add     dx, 16
        push    ax
        push    dx
        call    IsSolidAt
        test    ax, ax
        jz      .vertical           ; not standing on anything: keep falling
        mov     ax, [bx+E_X]
        cmp     word [bx+E_VX], 0
        jg      .edge_r
        dec     ax                  ; one pixel left of the sprite
        jmp     .edge_go
.edge_r:
        add     ax, 16
.edge_go:
        push    ax
        push    dx
        call    IsSolidAt
        test    ax, ax
        jnz     .vertical
.blocked:
        mov     [bx+E_X], si        ; undo the step and turn around
        mov     ax, di
        mov     [bx+E_XF], al
        push    bx
        call    TurnAround
        cmp     byte [bx+E_STATE], ES_SLIDE
        jne     .vertical
        mov     byte [bx+E_GRACE], 0 ; shells keep sliding, no cooldown needed
.vertical:
        ; ---------- gravity and floor ----------
        mov     ax, [bx+E_VY]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL
        jle     .gok
        mov     ax, MAX_FALL
.gok:   mov     [bx+E_VY], ax
        mov     si, [bx+E_Y]
        add     si, 16              ; old bottom edge
        lea     ax, [bx+E_Y]
        push    ax
        lea     ax, [bx+E_YF]
        push    ax
        push    word [bx+E_VY]
        call    AddVelocity
        cmp     word [bx+E_VY], 0
        jl      .done
        mov     dx, [bx+E_Y]
        add     dx, 16              ; new bottom edge
        mov     ax, [bx+E_X]
        add     ax, 4
        push    ax
        push    dx
        call    IsSolidAt
        test    ax, ax
        jnz     .land
        mov     ax, [bx+E_X]
        add     ax, 11
        push    ax
        push    dx
        call    IsSolidAt
        test    ax, ax
        jz      .done
.land:  mov     ax, dx
        shr     ax, 4
        shl     ax, 4               ; top of the tile
        cmp     si, ax
        jg      .done               ; already below it (falling into a pit)
        sub     ax, 16
        mov     [bx+E_Y], ax
        mov     byte [bx+E_YF], 0
        mov     word [bx+E_VY], 0
        jmp     .done
.remove:
        mov     byte [bx+E_TYPE], ET_NONE
.done:  popa
        pop     bp
        ret     2

; ------------------------------------------------------------
; ResolveEnemyPairs   enemy vs enemy: sliding shells kill (+500),
; other pairs turn around (also off stationary shells)
; ------------------------------------------------------------
ResolveEnemyPairs:
        pusha
        mov     si, enemy_table
        mov     dx, MAX_ENEMIES-1
.outer: mov     di, si
        add     di, E_SIZE
        mov     cx, dx
.inner: push    si
        push    di
        call    PairCheck
        add     di, E_SIZE
        loop    .inner
        add     si, E_SIZE
        dec     dx
        jnz     .outer
        popa
        ret

; ------------------------------------------------------------
; PairCheck(p1, p2)   one pair of records
; ------------------------------------------------------------
PairCheck:
        push    bp
        mov     bp, sp
        pusha
        mov     bx, [bp+6]
        mov     si, [bp+4]
        mov     al, [bx+E_TYPE]     ; both must be Goomba or Koopa
        cmp     al, ET_GOOMBA
        jb      .out
        cmp     al, ET_KOOPA
        ja      .out
        mov     al, [si+E_TYPE]
        cmp     al, ET_GOOMBA
        jb      .out
        cmp     al, ET_KOOPA
        ja      .out
        mov     al, [bx+E_STATE]    ; skip waiting and flat ones
        cmp     al, ES_WALK
        je      .st1
        cmp     al, ES_SHELL
        jb      .out
.st1:   mov     al, [si+E_STATE]
        cmp     al, ES_WALK
        je      .st2
        cmp     al, ES_SHELL
        jb      .out
.st2:   mov     ax, [bx+E_X]
        add     ax, 2
        push    ax
        push    word [bx+E_Y]
        push    word 12
        push    word 16
        mov     ax, [si+E_X]
        add     ax, 2
        push    ax
        push    word [si+E_Y]
        push    word 12
        push    word 16
        call    RectOverlap
        test    ax, ax
        jz      .out
        mov     al, [bx+E_STATE]
        mov     ah, [si+E_STATE]
        cmp     al, ES_SLIDE
        je      .p1slides
        cmp     ah, ES_SLIDE
        je      .p2slides
        cmp     byte [bx+E_GRACE], 0 ; plain contact: turn around
        jne     .out
        cmp     al, ES_WALK
        jne     .tn2
        push    bx
        call    TurnAround
.tn2:   cmp     ah, ES_WALK
        jne     .out
        push    si
        call    TurnAround
        jmp     .out
.p1slides:
        mov     byte [si+E_TYPE], ET_NONE
        push    word 500
        call    AddScore
        push    word [si+E_X]
        push    word [si+E_Y]
        push    word 500
        call    PopupAdd
        cmp     ah, ES_SLIDE
        jne     .out
        mov     byte [bx+E_TYPE], ET_NONE
        jmp     .out
.p2slides:
        mov     byte [bx+E_TYPE], ET_NONE
        push    word 500
        call    AddScore
        push    word [bx+E_X]
        push    word [bx+E_Y]
        push    word 500
        call    PopupAdd
.out:   popa
        pop     bp
        ret     4

; ------------------------------------------------------------
; SpawnMushroom(x, y)   put a walking mushroom into a free slot
; Inputs : [bp+6]=x [bp+4]=y (top-left, world pixels)
; ------------------------------------------------------------
SpawnMushroom:
        push    bp
        mov     bp, sp
        pusha
        mov     bx, enemy_table
        mov     cx, MAX_ENEMIES
.find:  cmp     byte [bx+E_TYPE], ET_NONE
        je      .found
        add     bx, E_SIZE
        loop    .find
        jmp     .out                ; no free slot
.found: mov     byte [bx+E_TYPE], ET_MUSH
        mov     byte [bx+E_STATE], ES_WALK
        mov     ax, [bp+6]
        mov     [bx+E_X], ax
        mov     ax, [bp+4]
        mov     [bx+E_Y], ax
        mov     byte [bx+E_XF], 0
        mov     byte [bx+E_YF], 0
        mov     word [bx+E_VX], MUSH_SPEED
        mov     word [bx+E_VY], 0
        mov     word [bx+E_TIMER], 0
        mov     byte [bx+E_DIR], 0
        mov     byte [bx+E_GRACE], 0
.out:   popa
        pop     bp
        ret     4

; ------------------------------------------------------------
; ResolveMarioEnemies   Mario vs every record (frame step 5):
; stomp, hurt, kick, mushroom pick-up.  Rules: Sections 5.4-5.7
; ------------------------------------------------------------
ResolveMarioEnemies:
        pusha
        mov     si, enemy_table
        mov     cx, MAX_ENEMIES
.next:  cmp     byte [si+E_TYPE], ET_NONE
        je      .skip
        mov     al, [si+E_STATE]
        cmp     al, ES_WALK
        je      .test
        cmp     al, ES_SHELL
        jb      .skip               ; waiting or flat
.test:  push    si
        call    MarioOverlapsEnemy
        test    ax, ax
        jz      .skip
        push    si
        call    MarioContact
.skip:  add     si, E_SIZE
        loop    .next
        popa
        ret

; ------------------------------------------------------------
; StompScore   points for the next stomp in the chain, counter +1
; (11th stomp and later = 1-UP)
; ------------------------------------------------------------
StompScore:
        push    ax
        push    bx
        xor     bx, bx
        mov     bl, [stomp_chain]
        cmp     bl, 10
        jb      .points
        call    AddLife
        jmp     .count
.points:
        shl     bx, 1
        push    word [stomp_points+bx]
        call    AddScore
        push    word [stomp_points+bx]
        call    PopupAtMario
        SOUND   SND_STOMP, 3
.count: cmp     byte [stomp_chain], 255
        je      .out
        inc     byte [stomp_chain]
.out:   pop     bx
        pop     ax
        ret

; ------------------------------------------------------------
; StompBounce(top)   bounce Mario off an enemy whose top edge is
; at y = top (higher bounce while Space is held)
; ------------------------------------------------------------
StompBounce:
        push    bp
        mov     bp, sp
        push    ax
        mov     ax, [bp+4]
        mov     [mario_y], ax       ; feet on the enemy's head
        mov     byte [mario_yf], 0
        mov     word [mario_vy], BOUNCE
        cmp     byte [keys+SC_SPACE], 0
        je      .go
        mov     word [mario_vy], BOUNCE_HI
.go:    mov     byte [on_ground], 0
        pop     ax
        pop     bp
        ret     2

; ------------------------------------------------------------
; MarioContact(ptr)   decide what a touching record does
; ------------------------------------------------------------
MarioContact:
        push    bp
        mov     bp, sp
        pusha
        mov     bx, [bp+4]
        cmp     byte [bx+E_TYPE], ET_MUSH
        je      .mushroom
        mov     al, [bx+E_STATE]
        cmp     al, ES_WALK
        je      .walker
        cmp     byte [bx+E_GRACE], 0
        jne     .out                ; kick grace: ignore Mario
        cmp     al, ES_SHELL
        je      .kick
        ; ---- sliding shell ----
        push    bx
        call    StompTest
        test    ax, ax
        jz      .hurt
        mov     byte [bx+E_STATE], ES_SHELL      ; stomp stops it
        mov     word [bx+E_VX], 0
        mov     byte [bx+E_GRACE], KICK_GRACE
        call    StompScore
        push    word [bx+E_Y]
        call    StompBounce
        jmp     .out
.kick:  push    word 400
        call    AddScore
        push    word 400
        call    PopupAtMario
        SOUND   SND_KICK, 4
        mov     byte [bx+E_STATE], ES_SLIDE
        mov     byte [bx+E_GRACE], KICK_GRACE
        mov     ax, [mario_x]
        cmp     ax, [bx+E_X]
        jl      .kick_r
        mov     word [bx+E_VX], -SHELL_SPEED     ; Mario on the right: slide left
        mov     byte [bx+E_DIR], 1
        jmp     .kick_b
.kick_r:
        mov     word [bx+E_VX], SHELL_SPEED
        mov     byte [bx+E_DIR], 0
.kick_b:
        push    bx
        call    StompTest
        test    ax, ax
        jz      .out
        push    word [bx+E_Y]
        call    StompBounce
        jmp     .out
.walker:
        push    bx
        call    StompTest
        test    ax, ax
        jz      .hurt
        cmp     byte [bx+E_TYPE], ET_KOOPA
        je      .koopa
        mov     byte [bx+E_STATE], ES_FLAT       ; Goomba: flatten
        mov     word [bx+E_TIMER], FLAT_FRAMES
        mov     word [bx+E_VX], 0
        jmp     .score
.koopa: mov     byte [bx+E_STATE], ES_SHELL      ; Koopa: becomes a shell
        mov     word [bx+E_VX], 0
        mov     byte [bx+E_GRACE], KICK_GRACE
.score: call    StompScore
        push    word [bx+E_Y]
        call    StompBounce
        jmp     .out
.hurt:  call    HurtMario
        jmp     .out
.mushroom:
        push    word 1000
        call    AddScore
        push    word 1000
        call    PopupAtMario
        SOUND   SND_POWERUP, 8
        mov     byte [hp], 2
        mov     byte [form], 1      ; feet stay fixed: y is the feet row
        mov     byte [bx+E_TYPE], ET_NONE
.out:   popa
        pop     bp
        ret     2
