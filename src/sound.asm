; ============================================================
; sound.asm  -  Bonus: sound effects on the PC speaker
; PIT channel 2 (ports 42h/43h) makes the tone, port 61h bits 0-1
; connect the speaker.  UpdateSound turns it off when the timer ends.
; ============================================================
%macro SOUND 2                      ; divisor, frames
        push    word %1
        push    word %2
        call    SoundPlay
%endmacro

; ------------------------------------------------------------
; SoundPlay(divisor, frames)   start a tone for a number of frames
; Inputs : [bp+6]=PIT divisor (1193182/Hz)  [bp+4]=frames   Output: none
; ------------------------------------------------------------
SoundPlay:
        push    bp
        mov     bp, sp
        push    ax
        cmp     byte [snd_on], 0
        je      .out
        mov     al, 0B6h            ; channel 2, lo/hi, square wave
        out     43h, al
        mov     ax, [bp+6]
        out     42h, al
        mov     al, ah
        out     42h, al
        in      al, 61h
        or      al, 3               ; speaker on
        out     61h, al
        mov     ax, [bp+4]
        mov     [snd_timer], ax
.out:   pop     ax
        pop     bp
        ret     4

; ------------------------------------------------------------
; UpdateSound   once per frame: count down and stop the tone
; ------------------------------------------------------------
UpdateSound:
        cmp     word [snd_timer], 0
        je      .out
        dec     word [snd_timer]
        jnz     .out
        call    SoundOff
.out:   ret

; ------------------------------------------------------------
; SoundOff   speaker off (also called on every exit path)
; ------------------------------------------------------------
SoundOff:
        push    ax
        in      al, 61h
        and     al, 0FCh
        out     61h, al
        mov     word [snd_timer], 0
        pop     ax
        ret

; ------------------------------------------------------------
; ToggleSound   M key: sound on/off
; ------------------------------------------------------------
ToggleSound:
        xor     byte [snd_on], 1
        call    SoundOff
        ret
