; ============================================================
; hud.asm  -  Module 13: score, health, lives and HUD (Section 5.14)
; ============================================================

; ------------------------------------------------------------
; AddScore(points)   32-bit score += points (ADD/ADC), clamp 999,999
; Input  : [bp+4] = points (0..65535)
; ------------------------------------------------------------
AddScore:
        push    bp
        mov     bp, sp
        push    ax
        mov     ax, [bp+4]
        add     [score_lo], ax
        adc     word [score_hi], 0
        cmp     word [score_hi], 0Fh        ; 999,999 = 000F423Fh
        jb      .out
        ja      .clamp
        cmp     word [score_lo], 423Fh
        jbe     .out
.clamp: mov     word [score_hi], 0Fh
        mov     word [score_lo], 423Fh
.out:   pop     ax
        pop     bp
        ret     2

; ------------------------------------------------------------
; AddLife   lives + 1, never above 99
; ------------------------------------------------------------
AddLife:
        cmp     byte [lives], MAX_LIVES
        jae     .out
        inc     byte [lives]
        SOUND   SND_ONEUP, 8
.out:   ret

; ------------------------------------------------------------
; AddCoin   coins + 1; at 100 coins: +1 life and coins back to 0
; ------------------------------------------------------------
AddCoin:
        SOUND   SND_COIN, 4
        inc     byte [coins]
        cmp     byte [coins], 100
        jb      .out
        mov     byte [coins], 0
        call    AddLife
.out:   ret

; ------------------------------------------------------------
; DrawHud   black strip (top 16 px) with all six fields
; ------------------------------------------------------------
DrawHud:
        pusha
        push    word 0
        push    word 0
        push    word SCREEN_W
        push    word 16
        push    word COL_BLACK
        call    FillRect
        ; labels (yellow) at y = 0
        push    word 4
        push    word 0
        push    word str_score
        push    word COL_YELLOW
        push    word 1
        call    DrawText
        push    word 68
        push    word 0
        push    word str_coins
        push    word COL_YELLOW
        push    word 1
        call    DrawText
        push    word 116
        push    word 0
        push    word str_world
        push    word COL_YELLOW
        push    word 1
        call    DrawText
        push    word 172
        push    word 0
        push    word str_time
        push    word COL_YELLOW
        push    word 1
        call    DrawText
        push    word 212
        push    word 0
        push    word str_lives
        push    word COL_YELLOW
        push    word 1
        call    DrawText
        push    word 256
        push    word 0
        push    word str_health
        push    word COL_YELLOW
        push    word 1
        call    DrawText
        ; values (white) at y = 8
        push    word 4
        push    word 8
        push    word [score_lo]
        push    word [score_hi]
        push    word 6
        push    word COL_WHITE
        call    DrawNumber32
        push    word 68
        push    word 8
        push    word str_x
        push    word COL_WHITE
        push    word 1
        call    DrawText
        xor     ax, ax
        mov     al, [coins]
        push    word 76
        push    word 8
        push    ax
        push    word 2
        push    word COL_WHITE
        call    DrawNumber
        push    word 116
        push    word 8
        push    word str_world_val
        push    word COL_WHITE
        push    word 1
        call    DrawText
        mov     ax, COL_WHITE       ; Bonus: "hurry" blink below 100 s
        cmp     word [time_left], HURRY_TIME
        jae     .timecol
        test    byte [frame_count], 8
        jz      .timecol
        mov     ax, COL_REDPURE
.timecol:
        push    word 172
        push    word 8
        push    word [time_left]
        push    word 3
        push    ax
        call    DrawNumber
        push    word 212
        push    word 8
        push    word str_x
        push    word COL_WHITE
        push    word 1
        call    DrawText
        xor     ax, ax
        mov     al, [lives]
        push    word 220
        push    word 8
        push    ax
        push    word 2
        push    word COL_WHITE
        call    DrawNumber
        ; hearts: ROM font character 3
        push    word 256
        push    word 8
        push    word 3
        push    word COL_REDPURE
        push    word 1
        call    DrawChar
        mov     ax, COL_DGRAY
        cmp     byte [hp], 2
        jne     .second
        mov     ax, COL_REDPURE
.second:
        push    word 266
        push    word 8
        push    word 3
        push    ax
        push    word 1
        call    DrawChar
        popa
        ret

; ------------------------------------------------------------
; LoadHighScore   Bonus: read HISCORE.DAT (4 bytes) if it exists
; ------------------------------------------------------------
LoadHighScore:
        pusha
        mov     word [hi_lo], 0
        mov     word [hi_hi], 0
        mov     dx, str_hiname
        mov     ax, 3D00h           ; open for reading
        int     21h
        jc      .out
        mov     bx, ax
        mov     dx, hi_lo
        mov     cx, 4
        mov     ah, 3Fh             ; read
        int     21h
        cmp     ax, 4
        je      .close
        mov     word [hi_lo], 0     ; short file: ignore it
        mov     word [hi_hi], 0
.close: mov     ah, 3Eh
        int     21h
.out:   popa
        ret

; ------------------------------------------------------------
; SaveHighScore   Bonus: if score > high score, store and write the file
; (errors such as a read-only disk are ignored)
; ------------------------------------------------------------
SaveHighScore:
        pusha
        mov     ax, [score_hi]
        cmp     ax, [hi_hi]
        ja      .new
        jb      .out
        mov     ax, [score_lo]
        cmp     ax, [hi_lo]
        jbe     .out
.new:   mov     ax, [score_lo]
        mov     [hi_lo], ax
        mov     ax, [score_hi]
        mov     [hi_hi], ax
        mov     dx, str_hiname
        xor     cx, cx
        mov     ah, 3Ch             ; create / truncate
        int     21h
        jc      .out
        mov     bx, ax
        mov     dx, hi_lo
        mov     cx, 4
        mov     ah, 40h             ; write
        int     21h
        mov     ah, 3Eh
        int     21h
.out:   popa
        ret
