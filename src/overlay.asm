; ====================================================================
; overlay.asm
; ====================================================================
; Post-render overlay: drops over the water, then splashes.
;
; Runs after RenderWater has rewritten the buffer, which is why none of it
; erases. PlotWaterPx is the shared single-pixel write.
; ====================================================================

; ==================================================
; Post-render overlay: drops over the water, then splashes.
; RenderWater rewrites the whole buffer, so nothing is erased.
; ==================================================
PlotOverWater:
        ldx #FALL_MAX-1
POW_F:  lda FallAct,x
        beq POW_FN
        lda FallPosHi,x
        sec
        sbc #SKY_SCAN
        bcc POW_FN
        cmp #WATER_H
        bcs POW_FN
        tay
        lda #15
        sta TmpM
        lda FallX,x
        jsr PlotWaterPx
POW_FN: dex
        bpl POW_F

        ldx #SPL_MAX-1
POW_S:  lda SplAct,x
        beq POW_SN
        jsr StampSplash
POW_SN: dex
        bpl POW_S
        rts

; X = splash slot.  X preserved.
StampSplash:
        sec
        sbc #1
        sta TmpM                ; age 0..SPL_AGES-1
        lda SplRow,x            ; pick the size class from the landing depth
        cmp #11
        bcc SS_C0
        cmp #22
        bcc SS_C1
        lda #12                 ; near
        bne SS_CD
SS_C1:  lda #6                  ; mid
        bne SS_CD
SS_C0:  lda #0                  ; far - falls through
SS_CD:  clc
        adc TmpM                ; class*6 + age
        tay
        lda StampOff,y
        sta StampI
        lda StampCnt,y
        sta StampN
SPL_L:
        ldy StampI
        lda StampDX,y
        clc
        adc SplX,x
        bmi SPL_N               ; off the left edge
        cmp #80
        bcs SPL_N
        sta TmpLo
        ldy StampI
        lda StampLum,y
        sta TmpM
        lda StampDY,y
        clc
        adc SplRow,x
        bmi SPL_N
        cmp #WATER_H
        bcs SPL_N
        tay
        lda TmpLo
        jsr PlotWaterPx
SPL_N:
        inc StampI
        dec StampN
        bne SPL_L
        rts

; A = x (0..79), Y = buffer row, TmpM = luminance 0..15.  X preserved.
PlotWaterPx:
        sta TmpX
        lda ScrLoTab,y
        sta SrcPtr
        lda ScrHiTab,y
        sta SrcPtr+1
        lda TmpX
        lsr
        tay
        lda TmpX
        and #1
        bne PWP_Odd
        lda (SrcPtr),y
        and #$0F
        sta TmpH
        lda TmpM
        asl
        asl
        asl
        asl
        ora TmpH
        sta (SrcPtr),y
        rts
PWP_Odd:
        lda (SrcPtr),y
        and #$F0
        ora TmpM
        sta (SrcPtr),y
        rts



; Splash stamps: a flash, then a ring opening outward, widening faster
; horizontally than vertically to match the flattened perspective.
; Three size classes of 6 ages each; index = class*6 + age.
;   entries 0..12  far   (13)
;          13..40  mid   (28)
;          41..76  near  (36)
StampOff:  .byte 0,2,5,7,9,11          ; far
           .byte 13,16,19,23,29,35     ; mid
           .byte 41,46,53,59,65,71     ; near
StampCnt:  .byte 2,3,2,2,2,2
           .byte 3,3,4,6,6,6
           .byte 5,7,6,6,6,6
StampDX:   ; far - stays tiny and flat
           .byte 0,1
           .byte 0,255,1
           .byte 255,2
           .byte 254,3
           .byte 253,4
           .byte 252,5
           ; mid
           .byte 0,255,1
           .byte 0,254,2
           .byte 253,3,0,0
           .byte 252,4,254,2,254,2
           .byte 250,6,252,4,252,4
           .byte 248,8,251,5,251,5
           ; near - widest, and two rows deep
           .byte 0,255,1,0,0
           .byte 0,254,2,255,1,255,1
           .byte 252,4,254,2,254,2
           .byte 249,7,252,4,252,4
           .byte 246,10,250,6,250,6
           .byte 243,13,248,8,248,8
StampDY:   .byte 0,0
           .byte 0,0,0
           .byte 0,0
           .byte 0,0
           .byte 0,0
           .byte 0,0
           .byte 0,0,0
           .byte 0,0,0
           .byte 0,0,255,1
           .byte 0,0,255,255,1,1
           .byte 0,0,255,255,1,1
           .byte 0,0,255,255,1,1
           .byte 0,0,0,255,1
           .byte 0,0,0,255,255,1,1
           .byte 0,0,255,255,1,1
           .byte 0,0,255,255,1,1
           .byte 0,0,254,254,2,2
           .byte 0,0,254,254,2,2
StampLum:  .byte 14,13
           .byte 15,13,13
           .byte 13,13
           .byte 12,12
           .byte 11,11
           .byte 10,10
           .byte 15,15,15
           .byte 15,13,13
           .byte 14,14,13,13
           .byte 13,13,12,12,12,12
           .byte 12,12,11,11,11,11
           .byte 11,11,10,10,10,10
           .byte 15,15,15,14,14
           .byte 15,14,14,13,13,13,13
           .byte 14,14,13,13,13,13
           .byte 13,13,12,12,12,12
           .byte 12,12,11,11,11,11
           .byte 11,11,10,10,10,10

