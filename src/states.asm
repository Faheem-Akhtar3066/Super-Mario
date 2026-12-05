; ============================================================
; states.asm  -  Module 14: game states and screens (Section 5.12)
; The main loop calls state_table[game_state] once per frame.
; ============================================================

; ------------------------------------------------------------
; Text helpers: DrawBox(x,y,w,h,border,fill)
; ------------------------------------------------------------
DrawBox:
        push    bp
        mov     bp, sp
        pusha
        push    word [bp+14]
        push    word [bp+12]
        push    word [bp+10]
        push    word [bp+8]
        push    word [bp+6]
        call    FillRect
        mov     ax, [bp+14]
        add     ax, 2
        push    ax
        mov     ax, [bp+12]
        add     ax, 2
        push    ax
        mov     ax, [bp+10]
        sub     ax, 4
        push    ax
        mov     ax, [bp+8]
        sub     ax, 4
        push    ax
        push    word [bp+4]
        call    FillRect
        popa
        pop     bp
        ret     12

; ------------------------------------------------------------
; Text(x, y, string, colour, scale) shortcut = DrawText
; ------------------------------------------------------------
%macro TEXT 5                       ; x, y, string, colour, scale
        push    word %1
        push    word %2
        push    word %3
        push    word %4
        push    word %5
        call    DrawText
%endmacro

; ------------------------------------------------------------
; StateTitle   title screen: Up/Down, Enter, Esc, F4 colour test
; ------------------------------------------------------------
StateTitle:
        pusha
        push    word SC_F4
        call    WasKeyHit
        test    ax, ax
        jz      .keys
        xor     byte [title_test], 1
.keys:  cmp     byte [title_test], 0
        jne     .testscreen
        push    word SC_UP
        call    WasKeyHit
        test    ax, ax
        jz      .down
        mov     byte [menu_sel], 0
.down:  push    word SC_DOWN
        call    WasKeyHit
        test    ax, ax
        jz      .enter
        mov     byte [menu_sel], 1
.enter: push    word SC_ESC
        call    WasKeyHit
        test    ax, ax
        jnz     .exit
        push    word SC_ENTER
        call    WasKeyHit
        test    ax, ax
        jz      .draw
        cmp     byte [menu_sel], 0
        jne     .exit
        call    NewGame
        call    ClearKeyHits
        mov     byte [game_state], ST_PLAYING
        jmp     .out
.exit:  mov     byte [game_state], ST_EXIT
        jmp     .out
.testscreen:
        call    ClearFrame
        call    TestScreen
        call    PresentFrame
        jmp     .out
.draw:  call    ClearFrame
        mov     word [camera_x], 0
        mov     byte [no_clouds], 1
        call    DrawScenery
        mov     byte [no_clouds], 0
        ; brick border (tile cells) and ground strip
        xor     si, si
.bcol:  mov     ax, si
        shl     ax, 4
        push    ax
        push    word 0
        push    word tile_brick
        push    word SPR_OPAQUE
        call    DrawSprite
        mov     ax, si
        shl     ax, 4
        push    ax
        push    word 176
        push    word tile_brick
        push    word SPR_OPAQUE
        call    DrawSprite
        mov     ax, si
        shl     ax, 4
        push    ax
        push    word 160
        push    word tile_ground
        push    word SPR_OPAQUE
        call    DrawSprite
        inc     si
        cmp     si, 20
        jb      .bcol
        mov     si, 16
.brow:  push    word 0
        mov     ax, si
        push    ax
        push    word tile_brick
        push    word SPR_OPAQUE
        call    DrawSprite
        push    word 304
        push    ax
        push    word tile_brick
        push    word SPR_OPAQUE
        call    DrawSprite
        add     si, 16
        cmp     si, 176
        jb      .brow
        TEXT    31, 31, str_title1, COL_YELLOW, 3        ; shadow
        TEXT    28, 28, str_title1, COL_REDPURE, 3
        TEXT    72, 80, str_title2, COL_WHITE, 2
        TEXT    96, 62, str_hi, COL_YELLOW, 1
        push    word 168
        push    word 62
        push    word [hi_lo]
        push    word [hi_hi]
        push    word 6
        push    word COL_WHITE
        call    DrawNumber32
        push    word 60
        push    word 104
        push    word 200
        push    word 56
        push    word COL_WHITE
        push    word COL_BLACK
        call    DrawBox
        TEXT    90, 116, str_start, COL_YELLOW, 2
        TEXT    90, 138, str_exit, COL_WHITE, 2
        mov     ax, 116
        cmp     byte [menu_sel], 0
        je      .cursor
        mov     ax, 138
.cursor:
        push    word 70
        push    ax
        push    word str_cursor
        push    word COL_YELLOW
        push    word 2
        call    DrawText
        TEXT    36, 164, str_group, COL_WHITE, 1
        push    word 24
        push    word 144
        push    word spr_mario_stand
        push    word 0
        call    DrawSprite
        push    word 276
        push    word 144
        push    word spr_goomba
        push    word 0
        call    DrawSprite
        push    word 0
        push    word PLAY_H
        push    word SCREEN_W
        push    word SCREEN_H-PLAY_H
        push    word COL_BLACK
        call    FillRect
        call    PresentFrame
.out:   popa
        ret

; ------------------------------------------------------------
; StatePlaying   one gameplay frame in the order of Section 5.13
; ------------------------------------------------------------
StatePlaying:
        pusha
        ; debug keys (listed in README)
        push    word SC_F1
        call    WasKeyHit
        test    ax, ax
        jz      .f2
        mov     word [time_left], 5
        mov     byte [clock_sub], 0
.f2:    push    word SC_F2
        call    WasKeyHit
        test    ax, ax
        jz      .f3
        mov     byte [coins], 99
.f3:    push    word SC_M
        call    WasKeyHit
        test    ax, ax
        jz      .f3b
        call    ToggleSound
.f3b:   push    word SC_F3
        call    WasKeyHit
        test    ax, ax
        jz      .pesc
        mov     byte [hp], 2
        mov     byte [form], 1
.pesc:  push    word SC_P
        call    WasKeyHit
        test    ax, ax
        jz      .esc
        mov     byte [game_state], ST_PAUSED
        jmp     .out
.esc:   push    word SC_ESC
        call    WasKeyHit
        test    ax, ax
        jz      .step3
        mov     byte [game_state], ST_TITLE
        call    ClearKeyHits
        jmp     .out
.step3: mov     ax, [mario_y]               ; 3. Mario
        mov     [mario_prev_y], ax
        call    MarioPhysics
        call    MoveMarioX
        call    MoveMarioY
        call    UpdateEnemies               ; 4. enemies, shells, mushrooms
        call    ResolveMarioEnemies         ; 5. stomp, hurt, kick, collect
        call    CollectCoins
        cmp     byte [game_state], ST_PLAYING
        jne     .draw                       ; died during step 5
        cmp     word [invuln_timer], 0      ; 6. clock and invulnerability
        je      .clock
        dec     word [invuln_timer]
.clock: inc     byte [clock_sub]
        cmp     byte [clock_sub], TICKS_PER_SEC
        jb      .step7
        mov     byte [clock_sub], 0
        dec     word [time_left]
        jnz     .step7
        push    word 0                      ; clock reached 0
        call    StartDying
        jmp     .draw
.step7: mov     ax, [mario_y]               ; 7. pit
        mov     bx, ax
        call    MarioHeight
        sub     bx, ax
        cmp     bx, PLAY_H
        jl      .flag
        push    word 1
        call    StartDying
        jmp     .draw
.flag:  call    CheckFlagPole
        test    ax, ax
        jz      .camera
        push    ax
        call    AddScore
        push    ax
        call    PopupAtMario
        SOUND   SND_FLAG, 12
        mov     byte [game_state], ST_WIN
        mov     byte [win_phase], 0
        mov     word [state_timer], 0
        mov     word [mario_vx], 0
        mov     word [mario_vy], 0
        mov     word [mario_x], FLAG_COL*16-6
        mov     byte [mario_xf], 0
        mov     byte [pose], 2
        mov     byte [facing], 0
.camera:
        call    UpdateCamera                ; 8. camera
        call    UpdateEffects
.draw:  call    DrawWorld                   ; 9. draw, 10. present
        call    PresentFrame
.out:   popa
        ret

; ------------------------------------------------------------
; StatePaused   frozen picture with a PAUSED box; P resumes, Esc = title
; ------------------------------------------------------------
StatePaused:
        pusha
        push    word SC_P
        call    WasKeyHit
        test    ax, ax
        jz      .esc
        mov     byte [game_state], ST_PLAYING
        jmp     .out
.esc:   push    word SC_ESC
        call    WasKeyHit
        test    ax, ax
        jz      .draw
        mov     byte [game_state], ST_TITLE
        call    ClearKeyHits
        jmp     .out
.draw:  call    DrawWorld
        push    word 80
        push    word 70
        push    word 160
        push    word 52
        push    word COL_WHITE
        push    word COL_BLACK
        call    DrawBox
        TEXT    112, 80, str_paused, COL_YELLOW, 2
        TEXT    96, 106, str_resume, COL_WHITE, 1
        call    PresentFrame
.out:   popa
        ret

; ------------------------------------------------------------
; StateDying   death animation (1.5 s), then Life-lost or Game over
; ------------------------------------------------------------
StateDying:
        pusha
        inc     word [state_timer]
        mov     ax, [mario_vy]
        add     ax, GRAVITY
        mov     [mario_vy], ax
        push    word mario_y
        push    word mario_yf
        push    ax
        call    AddVelocity
        call    DrawWorld
        call    PresentFrame
        cmp     word [state_timer], DEATH_FRAMES
        jb      .out
        dec     byte [lives]
        mov     word [state_timer], 0
        mov     byte [game_state], ST_LIFELOST
        cmp     byte [lives], 0
        jne     .out
        mov     byte [game_state], ST_GAMEOVER
        call    SaveHighScore
.out:   popa
        ret

; ------------------------------------------------------------
; StateLifeLost   "WORLD 1-1  x N  LIVES LEFT" for 2 s, then restart
; ------------------------------------------------------------
StateLifeLost:
        pusha
        mov     al, COL_BLACK
        call    FillScreenBlack
        TEXT    96, 40, str_lifelost1, COL_WHITE, 2
        push    word 96
        push    word 90
        push    word spr_mario_stand
        push    word 0
        call    DrawSprite
        TEXT    140, 94, str_x, COL_WHITE, 2
        xor     ax, ax
        mov     al, [lives]
        push    word 164
        push    word 94
        push    ax
        push    word 2
        push    word COL_WHITE
        call    DrawNumber
        TEXT    104, 140, str_lifelost2, COL_YELLOW, 2
        call    PresentFrame
        inc     word [state_timer]
        cmp     word [state_timer], LIFELOST_FRAMES
        jb      .out
        call    ResetLevel
        call    ClearKeyHits
        mov     byte [game_state], ST_PLAYING
.out:   popa
        ret

; FillScreenBlack: clear the frame buffer to black (full screen box)
FillScreenBlack:
        push    word 0
        push    word 0
        push    word SCREEN_W
        push    word SCREEN_H
        push    word COL_BLACK
        call    FillRect
        ret

; ------------------------------------------------------------
; StateWin   win sequence: slide down the pole, then disappear
; ------------------------------------------------------------
StateWin:
        pusha
        inc     word [state_timer]
        cmp     byte [win_phase], 0
        jne     .phase2
        mov     ax, [mario_y]               ; slide down to the base block
        add     ax, WIN_SLIDE_SPEED
        cmp     ax, BASE_TOP_Y
        jl      .slide
        mov     ax, BASE_TOP_Y
        mov     byte [win_phase], 1
        mov     word [state_timer], 0
        mov     byte [mario_hidden], 1      ; walks into the castle: disappears
.slide: cmp     word [mario_y], BASE_TOP_Y
        jle     .set
        mov     ax, [mario_y]               ; already below the base: skip slide
        mov     byte [win_phase], 1
        mov     word [state_timer], 0
        mov     byte [mario_hidden], 1
.set:   mov     [mario_y], ax
        jmp     .draw
.phase2:
        cmp     word [state_timer], WIN_WAIT_FRAMES
        jb      .draw
        mov     byte [game_state], ST_COMPLETE
        mov     word [state_timer], 0
        mov     ax, [score_lo]
        mov     [score_before], ax
        mov     ax, [time_left]             ; bonus = time left * 50
        mov     cx, 50
        mul     cx
        mov     [bonus_value], ax
        push    ax
        call    AddScore
        call    SaveHighScore
.draw:  call    UpdateCamera
        call    DrawWorld
        call    PresentFrame
        popa
        ret

; ------------------------------------------------------------
; StateComplete   Level Complete screen; Enter returns to the title
; ------------------------------------------------------------
StateComplete:
        pusha
        push    word SC_ENTER
        call    WasKeyHit
        test    ax, ax
        jz      .draw
        mov     byte [game_state], ST_TITLE
        call    ClearKeyHits
        jmp     .out
.draw:  call    FillScreenBlack
        push    word 20
        push    word 12
        push    word 280
        push    word 168
        push    word COL_YELLOW
        push    word 21
        call    DrawBox
        TEXT    40, 24, str_complete, COL_YELLOW, 2
        TEXT    48, 60, str_score, COL_WHITE, 1
        push    word 180
        push    word 60
        push    word [score_before]
        push    word 0
        push    word 6
        push    word COL_WHITE
        call    DrawNumber32
        TEXT    48, 78, str_coins, COL_WHITE, 1
        TEXT    180, 78, str_x, COL_WHITE, 1
        xor     ax, ax
        mov     al, [coins]
        push    word 188
        push    word 78
        push    ax
        push    word 2
        push    word COL_WHITE
        call    DrawNumber
        TEXT    48, 96, str_tleft, COL_WHITE, 1
        push    word 180
        push    word 96
        push    word [time_left]
        push    word 3
        push    word COL_WHITE
        call    DrawNumber
        TEXT    216, 96, str_times50, COL_WHITE, 1
        TEXT    48, 114, str_tbonus, COL_WHITE, 1
        TEXT    180, 114, str_plus, COL_WHITE, 1
        push    word 190
        push    word 114
        push    word [bonus_value]
        push    word 5
        push    word COL_WHITE
        call    DrawNumber
        TEXT    48, 132, str_fscore, COL_WHITE, 1
        push    word 180
        push    word 132
        push    word [score_lo]
        push    word [score_hi]
        push    word 6
        push    word COL_YELLOW
        call    DrawNumber32
        TEXT    72, 158, str_enter_cont, COL_LGREEN, 1
        call    PresentFrame
.out:   popa
        ret

; ------------------------------------------------------------
; StateGameOver   final score; Enter returns to the title
; ------------------------------------------------------------
StateGameOver:
        pusha
        push    word SC_ENTER
        call    WasKeyHit
        test    ax, ax
        jz      .draw
        mov     byte [game_state], ST_TITLE
        call    ClearKeyHits
        jmp     .out
.draw:  call    FillScreenBlack
        push    word 20
        push    word 30
        push    word 280
        push    word 132
        push    word COL_REDPURE
        push    word COL_BLACK
        call    DrawBox
        TEXT    32, 48, str_gameover, COL_REDPURE, 2
        TEXT    78, 86, str_final, COL_WHITE, 1
        push    word 190
        push    word 86
        push    word [score_lo]
        push    word [score_hi]
        push    word 6
        push    word COL_WHITE
        call    DrawNumber32
        TEXT    78, 104, str_coinsx, COL_YELLOW, 1
        xor     ax, ax
        mov     al, [coins]
        push    word 134
        push    word 104
        push    ax
        push    word 2
        push    word COL_YELLOW
        call    DrawNumber
        TEXT    178, 104, str_timex, COL_YELLOW, 1
        push    word 226
        push    word 104
        push    word [time_left]
        push    word 3
        push    word COL_YELLOW
        call    DrawNumber
        TEXT    58, 136, str_enter_title, COL_LGREEN, 1
        call    PresentFrame
.out:   popa
        ret

; ------------------------------------------------------------
; StateExit   nothing to do: the main loop sees ST_EXIT and leaves
; ------------------------------------------------------------
StateExit:
        ret
