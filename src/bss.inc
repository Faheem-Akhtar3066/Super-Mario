; ============================================================
; bss.inc - uninitialised tables (all are initialised by code
; before first use: LoadLevel, InstallKeyboard, ResetEnemies)
; ============================================================
section .bss
map_original    resb LEVEL_BYTES    ; never changed after LoadLevel
map_work        resb LEVEL_BYTES    ; changed when blocks are hit
keys            resb 128            ; key-state table (1 = held)
key_hit         resb 128            ; set on key press, cleared by WasKeyHit
xlat_table      resb 256            ; letter -> value table for TranslateBlock
enemy_table     resb MAX_ENEMIES*E_SIZE
popup_table     resb POPUP_SLOTS*8  ; score pop-ups: x, y, value, timer (words)
