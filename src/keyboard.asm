; ============================================================
; keyboard.asm  -  Module 7: own INT 09h handler
; keys[sc] = 1 while held, key_hit[sc] = 1 once per fresh press.
; ============================================================

; ------------------------------------------------------------
; InstallKeyboard   save old INT 09h vector, clear tables, hook
; ------------------------------------------------------------
InstallKeyboard:
        push    ax
        push    bx
        push    cx
        push    dx
        push    di
        push    es
        mov     ax, 3509h
        int     21h                 ; ES:BX = old vector
        mov     [old_kb_off], bx
        mov     [old_kb_seg], es
        push    ds
        pop     es
        mov     di, keys
        mov     cx, 128             ; keys + key_hit = 256 bytes
        xor     ax, ax
        cld
        rep     stosw
        mov     byte [e0_flag], 0
        mov     dx, KeyboardISR
        mov     ax, 2509h
        int     21h
        mov     byte [kb_installed], 1
        pop     es
        pop     di
        pop     dx
        pop     cx
        pop     bx
        pop     ax
        ret

; ------------------------------------------------------------
; RemoveKeyboard   restore the original INT 09h (safe to call twice)
; ------------------------------------------------------------
RemoveKeyboard:
        push    ax
        push    dx
        push    ds
        cmp     byte [kb_installed], 0
        je      .out
        mov     dx, [old_kb_off]
        mov     ds, [old_kb_seg]
        mov     ax, 2509h
        int     21h
        pop     ds
        mov     byte [kb_installed], 0
        pop     dx
        pop     ax
        ret
.out:   pop     ds
        pop     dx
        pop     ax
        ret

; ------------------------------------------------------------
; KeyboardISR   hardware interrupt handler
; Reads port 60h. 0E0h/0E1h prefixes are remembered and skipped;
; the fake Shift codes that follow 0E0h are ignored so arrow keys
; never look like Left Shift. Bit 7 set = key release.
; ------------------------------------------------------------
KeyboardISR:
        push    ax
        push    bx
        push    ds
        push    cs
        pop     ds
        in      al, 60h
        cmp     al, 0E0h
        je      .prefix
        cmp     al, 0E1h
        je      .prefix
        mov     bl, al
        and     bl, 7Fh
        xor     bh, bh
        cmp     byte [e0_flag], 0
        je      .normal
        mov     byte [e0_flag], 0
        cmp     bl, 2Ah             ; fake shifts after E0
        je      .done
        cmp     bl, 36h
        je      .done
.normal:
        test    al, 80h
        jnz     .release
        cmp     byte [keys+bx], 0
        jne     .held
        mov     byte [key_hit+bx], 1
.held:  mov     byte [keys+bx], 1
        jmp     .done
.release:
        mov     byte [keys+bx], 0
        jmp     .done
.prefix:
        mov     byte [e0_flag], 1
.done:  mov     al, 20h             ; end of interrupt
        out     20h, al
        pop     ds
        pop     bx
        pop     ax
        iret

; ------------------------------------------------------------
; IsKeyDown(scan)  Output: AX = 1 if held.   Input: [bp+4]
; ------------------------------------------------------------
IsKeyDown:
        push    bp
        mov     bp, sp
        push    bx
        mov     bx, [bp+4]
        xor     ax, ax
        mov     al, [keys+bx]
        pop     bx
        pop     bp
        ret     2

; ------------------------------------------------------------
; WasKeyHit(scan)  Output: AX = 1 if pressed since last call; clears it
; ------------------------------------------------------------
WasKeyHit:
        push    bp
        mov     bp, sp
        push    bx
        mov     bx, [bp+4]
        xor     ax, ax
        xchg    al, [key_hit+bx]
        pop     bx
        pop     bp
        ret     2

; ------------------------------------------------------------
; ClearKeyHits   forget pending key presses
; ------------------------------------------------------------
ClearKeyHits:
        push    ax
        push    cx
        push    di
        push    es
        push    ds
        pop     es
        mov     di, key_hit
        mov     cx, 64
        xor     ax, ax
        cld
        rep     stosw
        pop     es
        pop     di
        pop     cx
        pop     ax
        ret
