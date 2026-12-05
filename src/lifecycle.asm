; ============================================================
; lifecycle.asm  -  Module 15: death, restart, new game, clean exit
; ============================================================

; ------------------------------------------------------------
; ResetLevel   map, enemies, clock, camera, Mario back to the start
;              (score, coins and lives are kept)
; ------------------------------------------------------------
ResetLevel:
        call    ResetMap
        call    ResetEnemies
        call    ResetCamera
        mov     word [mario_x], MARIO_START_X
        mov     byte [mario_xf], 0
        mov     word [mario_y], MARIO_START_Y
        mov     byte [mario_yf], 0
        mov     word [mario_vx], 0
        mov     word [mario_vy], 0
        mov     word [mario_prev_y], MARIO_START_Y
        mov     byte [on_ground], 1
        mov     byte [form], 0
        mov     byte [hp], 1
        mov     word [invuln_timer], 0
        mov     byte [stomp_chain], 0
        mov     byte [facing], 0
        mov     byte [pose], 0
        mov     byte [jump_latch], 1
        mov     byte [mario_hidden], 0
        mov     word [time_left], LEVEL_TIME
        mov     byte [clock_sub], 0
        mov     word [pop_timer], 0
        mov     word [deb_timer], 0
        mov     byte [win_phase], 0
        call    ClearPopups
        ret

; ------------------------------------------------------------
; NewGame   score 0, coins 0, lives 3, then ResetLevel
; ------------------------------------------------------------
NewGame:
        mov     word [score_lo], 0
        mov     word [score_hi], 0
        mov     byte [coins], 0
        mov     byte [lives], START_LIVES
        call    ResetLevel
        ret

; ------------------------------------------------------------
; HurtMario   enemy contact: Super shrinks (2 s invulnerable),
;             Small dies.  Ignored while invulnerable.
; ------------------------------------------------------------
HurtMario:
        cmp     word [invuln_timer], 0
        jne     .out
        cmp     byte [hp], 2
        jne     .die
        mov     byte [hp], 1
        mov     byte [form], 0
        mov     word [invuln_timer], INVULN_FRAMES
        SOUND   SND_HURT, 8
        ret
.die:   push    word 0
        call    StartDying
.out:   ret

; ------------------------------------------------------------
; StartDying(kind)   enter DYING: kind 0 = hop (enemy / clock),
;                    kind 1 = pit (just keeps falling)
; ------------------------------------------------------------
StartDying:
        push    bp
        mov     bp, sp
        push    ax
        mov     ax, [bp+4]
        mov     [death_kind], al
        mov     byte [game_state], ST_DYING
        mov     word [state_timer], 0
        mov     word [mario_vx], 0
        mov     word [mario_vy], 0
        mov     word [invuln_timer], 0
        mov     byte [pose], 2
        SOUND   SND_DEATH, 15
        test    ax, ax
        jnz     .out
        mov     word [mario_vy], DEATH_HOP
.out:   pop     ax
        pop     bp
        ret     2

; ------------------------------------------------------------
; ExitGame   restore timer, keyboard, text mode, return to DOS.
;            Every exit path ends here.
; ------------------------------------------------------------
ExitGame:
        call    SoundOff
        call    RemoveTimer
        call    RemoveKeyboard
        push    word MODE_TEXT
        call    SetVideoMode
        mov     ax, 4C00h
        int     21h
