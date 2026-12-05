; ============================================================
; constants.inc  -  Named constants for Super Mario Engine
; Module 1. Only EQU values: no code, no data.
; ============================================================

; ---- Display (Appendix A.1) --------------------------------
SCREEN_W        equ 320
SCREEN_H        equ 200
PLAY_H          equ 192             ; map area height (12 rows)
VIDEO_SEG       equ 0A000h
TILE_SIZE       equ 16
FB_PARAS        equ 0FA0h           ; 64000 bytes / 16

MODE_TEXT       equ 0003h
MODE_VGA        equ 0013h

; ---- Palette indices (custom 24-entry palette, see data.inc) ---
COL_BLACK       equ 0
COL_BLUE        equ 1
COL_GREEN       equ 2
COL_RED         equ 4
COL_BROWN       equ 6
COL_LGRAY       equ 7
COL_DGRAY       equ 8
COL_SKY         equ 9
COL_LGREEN      equ 10
COL_LRED        equ 12
COL_SKIN        equ 13
COL_YELLOW      equ 14
COL_WHITE       equ 15
COL_OUTLINE     equ 16
COL_ORANGE      equ 17
COL_REDPURE     equ 22
COL_SKYTOP      equ 24              ; 4-band sky gradient: 24..27
COL_CLOUDSH     equ 28
COL_BUSHD       equ 29
COL_HILL        equ 30
COL_HILLD       equ 31
COL_CASTLE      equ 17
COL_CASTLED     equ 18
PAL_COUNT       equ 36

; ---- Scan codes (Appendix A.3) -----------------------------
SC_ESC          equ 01h
SC_ENTER        equ 1Ch
SC_P            equ 19h
SC_LSHIFT       equ 2Ah
SC_SPACE        equ 39h
SC_UP           equ 48h
SC_LEFT         equ 4Bh
SC_RIGHT        equ 4Dh
SC_DOWN         equ 50h
SC_F1           equ 3Bh             ; debug: time = 5 s
SC_F2           equ 3Ch             ; debug: coins = 99
SC_F3           equ 3Dh             ; debug: become Super Mario
SC_F4           equ 3Eh             ; title: show colour test screen
SC_M            equ 32h             ; toggle sound

; ---- Game limits (Appendix A.4) ----------------------------
START_LIVES     equ 3
MAX_LIVES       equ 99
LEVEL_TIME      equ 300
MAX_ENEMIES     equ 8
TICKS_PER_SEC   equ 30
INVULN_FRAMES   equ 60              ; 2 s
FLAT_FRAMES     equ 30              ; flat Goomba, 1 s
KICK_GRACE      equ 8
DEATH_FRAMES    equ 45              ; 1.5 s
LIFELOST_FRAMES equ 60              ; 2 s
WIN_SLIDE_SPEED equ 3
WIN_WAIT_FRAMES equ 30
POP_FRAMES      equ 20
PIT_DIVISOR     equ 39773           ; 1193182 / 30 Hz

; ---- Level ---------------------------------------------------
LEVEL_COLS      equ 60
LEVEL_ROWS      equ 12
LEVEL_BYTES     equ LEVEL_COLS*LEVEL_ROWS
LEVEL_W_PX      equ 960
CAM_MAX         equ 640
MARIO_MAX_X     equ 944
FLAG_COL        equ 57
BASE_TOP_Y      equ 144             ; top of flag base block
MARIO_START_X   equ 32
MARIO_START_Y   equ 160             ; feet y on row-9 standing level
HIT_L           equ 2               ; hitbox left offset from sprite x
HIT_R           equ 13              ; hitbox right offset (inclusive)
HIT_W           equ 12

; ---- Tile codes (Appendix A.2) ---------------------------------
T_SKY           equ 0
T_GROUND        equ 1
T_BRICK         equ 2
T_QCOIN         equ 3
T_QMUSH         equ 4
T_EMPTY         equ 5
T_PIPE_TL       equ 6
T_PIPE_TR       equ 7
T_PIPE_BL       equ 8
T_PIPE_BR       equ 9
T_STAIR         equ 10
T_COIN          equ 11
T_POLE          equ 12

; ---- Sprite draw flags ---------------------------------------
SPR_MIRROR      equ 1
SPR_TALL        equ 2               ; 16x32 instead of 16x16
SPR_BLINK       equ 4               ; draw only on even frames
SPR_OPAQUE      equ 8               ; no transparent pixels (fast blit)

; ---- Physics, 8.8 fixed point (Appendix A.5) ----------------
ACC_WALK        equ 0020h
FRICTION        equ 0010h
BRAKE           equ 0040h
MAX_WALK        equ 0180h
MAX_RUN         equ 0280h
GRAVITY         equ 0040h
JUMP_V          equ 0FA80h          ; -5.5
JUMP_CUT        equ 0FE00h          ; -2.0
MAX_FALL        equ 0400h
BOUNCE          equ 0FD00h          ; -3.0
BOUNCE_HI       equ 0FB00h          ; -5.0 (jump held)
DEATH_HOP       equ 0FB40h          ; about 45 px up
GOOMBA_SPEED    equ 0080h
KOOPA_SPEED     equ 00C0h
SHELL_SPEED     equ 0300h
MUSH_SPEED      equ 0100h

; ---- Enemy record layout (16 bytes) ---------------------------
E_TYPE          equ 0
E_STATE         equ 1
E_X             equ 2               ; word, world pixels
E_XF            equ 4               ; byte, fraction
E_YF            equ 5
E_Y             equ 6               ; word, top edge
E_VX            equ 8               ; word, signed 8.8
E_VY            equ 10
E_TIMER         equ 12
E_DIR           equ 14              ; 0 right, 1 left
E_GRACE         equ 15
E_SIZE          equ 16

ET_NONE         equ 0
ET_GOOMBA       equ 1
ET_KOOPA        equ 2
ET_MUSH         equ 3

ES_WAIT         equ 0
ES_WALK         equ 1
ES_FLAT         equ 2
ES_SHELL        equ 3
ES_SLIDE        equ 4

; ---- Game states (Section 5.12) ------------------------------
ST_TITLE        equ 0
ST_PLAYING      equ 1
ST_PAUSED       equ 2
ST_DYING        equ 3
ST_LIFELOST     equ 4
ST_WIN          equ 5
ST_COMPLETE     equ 6
ST_GAMEOVER     equ 7
ST_EXIT         equ 8

; ---- Bonus: sound (PC speaker divisor = 1193182 / frequency) ------
SND_JUMP        equ 2281            ; 523 Hz
SND_COIN        equ 761             ; 1568 Hz
SND_STOMP       equ 4554            ; 262 Hz
SND_KICK        equ 3044            ; 392 Hz
SND_POWERUP     equ 1522            ; 784 Hz
SND_BRICK       equ 6088            ; 196 Hz
SND_HURT        equ 9179            ; 130 Hz
SND_DEATH       equ 12175           ; 98 Hz
SND_ONEUP       equ 1140            ; 1047 Hz
SND_FLAG        equ 905             ; 1319 Hz
POPUP_SLOTS     equ 4
POPUP_FRAMES    equ 30
HURRY_TIME      equ 100
