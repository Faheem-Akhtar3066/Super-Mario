; ============================================================
; physics.asm  -  Module 9: player movement and physics (Section 5.2)
; Positions: whole pixels (word) + fraction (byte). Velocities are
; signed 8.8 words. Hero data lives in data.inc (mario_*).
; ============================================================

; ------------------------------------------------------------
; AddVelocity(pix_ptr, frac_ptr, velocity)
; position (pix:frac) += signed 8.8 velocity
; Inputs : [bp+8]=address of whole-pixel word [bp+6]=address of
;          fraction byte [bp+4]=velocity      Output: none
; Changes: none (flags only)
; ------------------------------------------------------------
AddVelocity:
        push    bp
        mov     bp, sp
        push    ax
        push    bx
        mov     bx, [bp+6]
        mov     ax, [bp+4]
        add     [bx], al            ; fraction += low byte -> carry
        mov     al, ah
        cbw                         ; AX = signed whole part
        mov     bx, [bp+8]
        adc     [bx], ax            ; pixels += whole part + carry
        pop     bx
        pop     ax
        pop     bp
        ret     6

; ------------------------------------------------------------
; MarioHeight   Output: AX = 16 (Small) or 32 (Super)
; ------------------------------------------------------------
MarioHeight:
        mov     ax, 16
        cmp     byte [form], 0
        je      .out
        mov     ax, 32
.out:   ret

; ------------------------------------------------------------
; MarioPhysics   keys -> velocities (no movement yet)
; Walk/run acceleration, braking, friction, ground-only jump with
; latch (no re-jump while Space is held), variable jump height,
; gravity with terminal speed, and the pose.
; ------------------------------------------------------------
MarioPhysics:
        pusha
        mov     bx, MAX_WALK
        cmp     byte [keys+SC_LSHIFT], 0
        je      .gotmax
        mov     bx, MAX_RUN
.gotmax:
        mov     al, [keys+SC_RIGHT]
        mov     ah, [keys+SC_LEFT]
        cmp     al, ah
        je      .friction           ; none or both held
        test    al, al
        jz      .left
        mov     byte [facing], 0    ; ---- right ----
        mov     ax, [mario_vx]
        test    ax, ax
        jns     .accr
        add     ax, BRAKE           ; turning around: brake harder
        jmp     .clampr
.accr:  add     ax, ACC_WALK
.clampr:
        cmp     ax, bx
        jle     .storer
        mov     ax, bx
.storer:
        mov     [mario_vx], ax
        jmp     .vertical
.left:  mov     byte [facing], 1    ; ---- left ----
        mov     ax, [mario_vx]
        test    ax, ax
        jle     .accl
        sub     ax, BRAKE
        jmp     .clampl
.accl:  sub     ax, ACC_WALK
.clampl:
        mov     dx, bx
        neg     dx
        cmp     ax, dx
        jge     .storel
        mov     ax, dx
.storel:
        mov     [mario_vx], ax
        jmp     .vertical
.friction:
        mov     ax, [mario_vx]
        test    ax, ax
        jz      .vertical
        js      .fneg
        sub     ax, FRICTION
        jns     .fstore
        xor     ax, ax
        jmp     .fstore
.fneg:  add     ax, FRICTION
        jle     .fstore
        xor     ax, ax
.fstore:
        mov     [mario_vx], ax

.vertical:
        cmp     byte [keys+SC_SPACE], 0
        jne     .spacedown
        mov     byte [jump_latch], 0
        mov     ax, [mario_vy]      ; Space released: cut the jump short
        cmp     ax, JUMP_CUT
        jge     .gravity
        mov     word [mario_vy], JUMP_CUT
        jmp     .gravity
.spacedown:
        cmp     byte [on_ground], 0
        je      .gravity            ; no double jump
        cmp     byte [jump_latch], 0
        jne     .gravity
        mov     word [mario_vy], JUMP_V
        mov     byte [on_ground], 0
        mov     byte [jump_latch], 1
        SOUND   SND_JUMP, 4
.gravity:
        mov     ax, [mario_vy]
        add     ax, GRAVITY
        cmp     ax, MAX_FALL
        jle     .gstore
        mov     ax, MAX_FALL
.gstore:
        mov     [mario_vy], ax
        mov     byte [pose], 2      ; pose: jump in the air
        cmp     byte [on_ground], 0
        je      .done
        mov     byte [pose], 0
        cmp     word [mario_vx], 0
        je      .done
        mov     byte [pose], 1
.done:  popa
        ret
