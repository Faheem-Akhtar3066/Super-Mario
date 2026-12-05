; ============================================================
; timer.asm  -  Module 8: timer interrupt and game clock
; The PIT is reprogrammed to 30 Hz. The handler counts ticks and
; chains to the original INT 08h at the original 18.2 Hz average
; rate (fractional accumulator), so the DOS clock stays correct.
; ============================================================

; ------------------------------------------------------------
; InstallTimer   save INT 08h, hook it, set PIT channel 0 to 30 Hz
; ------------------------------------------------------------
InstallTimer:
        push    ax
        push    bx
        push    dx
        push    es
        mov     ax, 3508h
        int     21h
        mov     [old_timer_off], bx
        mov     [old_timer_seg], es
        mov     word [pit_accum], 0
        mov     word [tick_count], 0
        mov     word [last_tick], 0
        mov     dx, TimerISR
        mov     ax, 2508h
        int     21h
        cli
        mov     al, 36h             ; channel 0, lo/hi byte, mode 3
        out     43h, al
        mov     ax, PIT_DIVISOR
        out     40h, al
        mov     al, ah
        out     40h, al
        sti
        mov     byte [timer_installed], 1
        pop     es
        pop     dx
        pop     bx
        pop     ax
        ret

; ------------------------------------------------------------
; RemoveTimer   restore the vector and the 18.2 Hz PIT rate
; ------------------------------------------------------------
RemoveTimer:
        push    ax
        push    dx
        push    ds
        cmp     byte [timer_installed], 0
        je      .out
        mov     dx, [old_timer_off]
        mov     ds, [old_timer_seg]
        mov     ax, 2508h
        int     21h
        pop     ds
        cli
        mov     al, 36h
        out     43h, al
        xor     al, al              ; divisor 0 = 65536
        out     40h, al
        out     40h, al
        sti
        mov     byte [timer_installed], 0
        pop     dx
        pop     ax
        ret
.out:   pop     ds
        pop     dx
        pop     ax
        ret

; ------------------------------------------------------------
; TimerISR   count a tick; chain to the old handler when the
;            18.2 Hz accumulator wraps (old handler sends EOI)
; ------------------------------------------------------------
TimerISR:
        push    ax
        push    ds
        push    cs
        pop     ds
        inc     word [tick_count]
        add     word [pit_accum], PIT_DIVISOR
        jc      .chain
        mov     al, 20h
        out     20h, al
        pop     ds
        pop     ax
        iret
.chain: pop     ds
        pop     ax
        jmp     far [cs:old_timer_off]

; ------------------------------------------------------------
; WaitTick   block until the tick counter changes (one game frame)
; ------------------------------------------------------------
WaitTick:
        push    ax
.wait:  mov     ax, [tick_count]
        cmp     ax, [last_tick]
        je      .wait
        mov     [last_tick], ax
        pop     ax
        ret
