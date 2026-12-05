; ============================================================
; camera.asm  -  Module 6: camera and scrolling (Section 5.3)
; screen_x = world_x - camera_x. The camera follows Mario once he
; passes screen x 160, never moves left, stops at CAM_MAX.
; ============================================================

; ------------------------------------------------------------
; ResetCamera   camera_x := 0
; ------------------------------------------------------------
ResetCamera:
        mov     word [camera_x], 0
        ret

; ------------------------------------------------------------
; UpdateCamera   once per frame, after Mario has moved
; Rules: follow, clamp to 640, never decrease, left wall, right end
; ------------------------------------------------------------
UpdateCamera:
        push    ax
        mov     ax, [mario_x]
        sub     ax, [camera_x]      ; screen_x
        cmp     ax, 160
        jle     .leftwall
        mov     ax, [mario_x]
        sub     ax, 160             ; new_camera
        cmp     ax, CAM_MAX
        jle     .maxok
        mov     ax, CAM_MAX
.maxok: cmp     ax, [camera_x]
        jle     .leftwall           ; never decrease
        mov     [camera_x], ax
.leftwall:
        mov     ax, [mario_x]
        cmp     ax, [camera_x]
        jge     .right
        mov     ax, [camera_x]      ; invisible wall on the left
        mov     [mario_x], ax
        mov     byte [mario_xf], 0
        mov     word [mario_vx], 0
.right: cmp     word [mario_x], MARIO_MAX_X
        jle     .done
        mov     word [mario_x], MARIO_MAX_X
        mov     byte [mario_xf], 0
        mov     word [mario_vx], 0
.done:  pop     ax
        ret
