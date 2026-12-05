; ============================================================
; data.inc - initialised data, grouped by purpose
; ============================================================
%macro ENEMY 2                      ; type, start column
        db      %1, ES_WAIT
        dw      %2*16               ; x
        db      0, 0                ; xf, yf
        dw      144                 ; y (top), stands on row 10
        dw      0, 0                ; vx, vy
        dw      0                   ; timer
        db      0, 0                ; dir, grace
%endmacro
%macro NOENEMY 0
        times E_SIZE db 0
%endmacro

; ---- graphics ------------------------------------------------
draw_segment    dw VIDEO_SEG        ; where drawing procedures write
fb_segment      dw 0                ; off-screen frame buffer segment
font_seg        dw 0                ; 8x8 BIOS font (INT 10h AX=1130h)
font_off        dw 0
frame_count     dw 0                ; incremented once per main-loop frame
spr_c0          dw 0                ; DrawSprite scratch (visible column range)
spr_c1          dw 0
dm_first        dw 0                ; DrawMap scratch
dm_off          dw 0
no_clouds       db 0                ; title screen: keep the sky clear behind the text

; ---- hero ----------------------------------------------------
mario_x         dw 0                ; world x, whole pixels (left edge)
mario_xf        db 0                ; x fraction (8.8)
mario_y         dw 0                ; y of the FEET (row just below them)
mario_yf        db 0
mario_vx        dw 0                ; signed 8.8
mario_vy        dw 0
mario_prev_y    dw 0                ; feet y at start of frame
on_ground       db 0
form            db 0                ; 0 small, 1 super
hp              db 1
invuln_timer    dw 0
stomp_chain     db 0
facing          db 0                ; 0 right, 1 left
pose            db 0                ; 0 stand, 1 run, 2 jump
jump_latch      db 0
mario_hidden    db 0

; ---- score / counters ---------------------------------------
score_lo        dw 0
score_hi        dw 0
coins           db 0
lives           db START_LIVES
time_left       dw LEVEL_TIME
clock_sub       db 0

; ---- camera / effects ---------------------------------------
camera_x        dw 0
pop_timer       dw 0                ; coin popping out of a block
pop_x           dw 0
pop_y           dw 0
deb_timer       dw 0                ; brick debris
deb_x           dw 0
deb_y           dw 0

; ---- game flow -------------------------------------------------
game_state      db ST_TITLE
state_timer     dw 0
menu_sel        db 0
death_kind      db 0
win_phase       db 0
score_before    dw 0                ; score (low word) shown on Level Complete
bonus_value     dw 0
title_test      db 0
flag_row        db 0

; ---- bonus: sound, high score ----------------------------------
snd_timer       dw 0
snd_on          db 1
hi_lo           dw 0                ; saved high score (32-bit), file HISCORE.DAT
hi_hi           dw 0

; ---- keyboard / timer ----------------------------------------
old_kb_off      dw 0
old_kb_seg      dw 0
old_timer_off   dw 0
old_timer_seg   dw 0
kb_installed    db 0
timer_installed db 0
e0_flag         db 0
tick_count      dw 0
last_tick       dw 0
pit_accum       dw 0

; ---- tables ---------------------------------------------------
state_table     dw StateTitle, StatePlaying, StatePaused, StateDying
                dw StateLifeLost, StateWin, StateComplete, StateGameOver, StateExit

stomp_points    dw 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000
flag_points     dw 5000, 5000, 2000, 800, 400, 400, 100     ; feet row 2..8

tile_sprite_table dw 0, tile_ground, tile_brick, tile_q, tile_q, tile_empty
                dw tile_pipe_tl, tile_pipe_tr, tile_pipe_bl, tile_pipe_br
                dw tile_stair, spr_coin, tile_pole
tile_flags      db 0, SPR_OPAQUE, SPR_OPAQUE, SPR_OPAQUE, SPR_OPAQUE, SPR_OPAQUE
                db 0, 0, 0, 0, SPR_OPAQUE, 0, 0

mario_sprites   dw spr_mario_stand, spr_mario_run, spr_mario_jump
super_sprites   dw spr_super_stand, spr_super_run, spr_super_jump

; letter -> palette index (sprite art)
SPR_CHARS       equ 21
sprite_charmap  db '.',0,  'K',16, 'R',4,  'B',1,  'N',6,  'S',13, 'Y',14, 'W',15
                db 'G',2,  'L',10, 'O',17, 'D',18, 'T',19, 'g',8,  'w',7,  'r',12
                db 'H',32, 'Z',33, 'U',34, 'V',35, 'E',29
; letter -> tile code (level text)
LEVEL_CHARS     equ 13
level_charmap   db '.',T_SKY,    'G',T_GROUND, 'B',T_BRICK,   '?',T_QCOIN, 'M',T_QMUSH
                db 'E',T_EMPTY,  '<',T_PIPE_TL,'>',T_PIPE_TR, '[',T_PIPE_BL,']',T_PIPE_BR
                db 'S',T_STAIR,  'o',T_COIN,    'F',T_POLE

; 6-bit RGB triples for DAC registers 0..23
palette_table   db  0, 0, 0,    6,10,50,    4,34, 6,    0,42,42
                db 56, 6, 6,   42, 0,42,   40,22, 6,   44,44,44
                db 22,22,22,   22,40,63,   30,58,24,   21,63,63
                db 63,24,24,   63,48,34,   63,58, 8,   63,63,63
                db  0, 0, 0,   58,30, 8,   28,14, 4,   52,40,18
                db 63,63, 0,   10,10,10,   63, 4, 4,    0,63, 0
                db 10,26,60,   18,34,62,   28,44,63,   40,54,63      ; 24..27 sky gradient
                db 38,46,58,    5,28, 6,   10,46,12,    4,30, 8      ; 28 cloud shade, 29 bush dark, 30/31 hill
                db 63,46,22,   34,14, 2,   63,63,36,   46,32, 0      ; 32/33 brick light/dark, 34/35 gold light/dark

; ---- text ---------------------------------------------------------
str_score       db 'SCORE',0
str_coins       db 'COINS',0
str_world       db 'WORLD',0
str_world_val   db '1-1',0
str_time        db 'TIME',0
str_lives       db 'LIVES',0
str_health      db 'HEALTH',0
str_x           db 'x',0
str_title1      db 'SUPER MARIO',0
str_title2      db 'E N G I N E',0
str_start       db 'START GAME',0
str_exit        db 'EXIT',0
str_cursor      db '>',0
str_group       db 'GROUP #00 | NAME1, NAME2, NAME3',0
str_paused      db 'PAUSED',0
str_resume      db 'Press P to resume',0
str_lifelost1   db 'WORLD 1-1',0
str_lifelost2   db 'LIVES LEFT',0
str_gameover    db 'G A M E  O V E R',0
str_final       db 'Final Score:',0
str_coinsx      db 'Coins:',0
str_timex       db 'Time:',0
str_enter_title db 'Press ENTER for the title',0
str_complete    db 'LEVEL COMPLETE!',0
str_tleft       db 'TIME LEFT',0
str_tbonus      db 'TIME BONUS',0
str_fscore      db 'FINAL SCORE',0
str_enter_cont  db 'Press ENTER to continue',0
str_times50     db 'x 50',0
str_plus        db '+',0
str_hiname      db 'HISCORE.DAT',0
str_hi          db 'HI-SCORE',0
str_nomem       db 'Not enough memory for the frame buffer.',13,10,'$'
str_testlabel   db 'COLOUR TEST - press F4',0

; ---- level text, sprite art, enemy start table --------------------
%include "src/level.inc"
%include "src/sprite_data.inc"

enemy_init:     ENEMY ET_GOOMBA, 12
                ENEMY ET_GOOMBA, 20
                ENEMY ET_KOOPA,  27
                ENEMY ET_GOOMBA, 34
                ENEMY ET_KOOPA,  38
                ENEMY ET_GOOMBA, 42
                NOENEMY                 ; free slots (mushrooms spawn here)
                NOENEMY

; ---- scenery: type (0 cloud, 1 bush, 2 hill), world x, y ----------
SCENERY_COUNT   equ 20
scenery_table   db 2
                dw 150, 112
                db 2
                dw 410, 112
                db 2
                dw 610, 112
                db 1
                dw 80, 144
                db 1
                dw 280, 144
                db 1
                dw 432, 144
                db 1
                dw 584, 144
                db 1
                dw 24, 144
                db 0
                dw 40, 40
                db 0
                dw 190, 62
                db 0
                dw 340, 34
                db 0
                dw 480, 56
                db 0
                dw 640, 38
                db 0
                dw 770, 60
                db 0
                dw 90, 84
                db 0
                dw 420, 80
                db 0
                dw 560, 90
                db 0
                dw 280, 96
                db 1
                dw 656, 144
                db 1
                dw 928+16, 144
