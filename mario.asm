; ============================================================
; mario.asm  -  Super Mario Engine (main file)
; Module 1: .COM skeleton. Build: build.bat  (nasm -f bin)
; All source files are %included, so NASM produces ONE binary.
; ============================================================
        bits    16
        cpu     286
        org     100h                ; .COM programs load at offset 100h

%include "src/constants.inc"

        jmp     start               ; skip over the data below

%include "src/data.inc"
%include "src/video.asm"
%include "src/framebuf.asm"
%include "src/sprites.asm"
%include "src/tiles.asm"
%include "src/keyboard.asm"
%include "src/timer.asm"
%include "src/sound.asm"
%include "src/camera.asm"
%include "src/physics.asm"
%include "src/collision.asm"
%include "src/enemies.asm"
%include "src/blocks.asm"
%include "src/hud.asm"
%include "src/render.asm"
%include "src/lifecycle.asm"
%include "src/states.asm"

; ---------------- program entry ------------------------------
start:
        cld
        call    SpritesInit         ; letters -> palette indices
        call    LoadLevel           ; level text -> tile maps
        call    AllocFrameBuffer
        test    ax, ax
        jnz     no_memory
        mov     ax, [fb_segment]
        mov     [draw_segment], ax  ; everything is drawn off-screen
        push    word MODE_VGA
        call    SetVideoMode
        push    word palette_table
        push    word PAL_COUNT
        call    LoadPalette
        call    GetFont
        call    ResetEnemies
        call    LoadHighScore       ; bonus: saved high score
        call    InstallKeyboard
        call    InstallTimer
        mov     byte [game_state], ST_TITLE

; ---------------- main loop: one iteration = one frame ----------
main_loop:
        call    WaitTick
        inc     word [frame_count]
        call    UpdateSound
        xor     bx, bx
        mov     bl, [game_state]
        shl     bx, 1
        call    word [state_table+bx]
        cmp     byte [game_state], ST_EXIT
        jne     main_loop
        jmp     ExitGame

no_memory:
        mov     dx, str_nomem
        mov     ah, 09h
        int     21h
        mov     ax, 4C01h
        int     21h

%include "src/bss.inc"
