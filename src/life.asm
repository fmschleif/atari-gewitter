; ====================================================================
; life.asm - who else is at the lake.  Vertical blank.
; ====================================================================
; A window on the hill, a character in COLPF3.  Fish: players 2 and 3, which
; nobody needs in the water.  A shooting star: the same two up
; among the clouds, where they are free as well.
; ====================================================================
LifeInit:
        ldx #VarsEnd-SpReq-1
        lda #0
LI_L:   sta SpReq,x
        dex
        cpx #$FF
        bne LI_L
        sta WatHP
        sta WatHP+1
        rts

LifeTick:
        inc LifeCnt
; --- the window: a candle ---
        lda PCur+P_WIN
        beq LT_Win
        lda RANDOM
        and #15
        bne LT_Shot             ; as it was
        lda RANDOM
        and #2
        ora #$18
        clc
        adc HueOfs
LT_Win: sta WinCol
; --- the shooting star ---
LT_Shot:
        ldx ShotT
        bne LS_Go
        lda PCur+P_SHOT
        beq LT_Fish
        dec PCur+P_SHOT         ; once
        dec PTgt+P_SHOT
        ldx #0
        inc ShotT
        bne LT_Fish             ; always
LS_Go:  lda #0                  ; a scanline a frame, four across
        sta Player2+TOPLINE+3,x
        sta Player2+TOPLINE+4,x
        sta Player3+TOPLINE+1,x
        sta Player3+TOPLINE+2,x
        inx
        cpx #26
        bcs LS_End
        stx ShotT
        lda #$F0
        sta Player2+TOPLINE+3,x
        sta Player3+TOPLINE+1,x
        lda #$0F
        sta Player2+TOPLINE+4,x
        sta Player3+TOPLINE+2,x
        bne LT_Fish             ; always
LS_End: lda #0
        sta ShotT

FISH_DIVE    = 84               ; its nose meets the water
; --- fish, one after the other: players 2 and 3, double width, on top of each
; other.  PRIOR's bit 5 ORs their colours, and that is the third one.
LT_Fish:
        lda PlMode              ; winter has the players, see flakes.asm
        bne LF_Ret
        lda FishT
        bne LF_Run
        sta WatHP
        sta WatHP+1
        sta WatSz
        lda FishGap
        beq LF_May
        dec FishGap
LF_Ret: rts
LF_May: lda PCur+P_FISH
        beq LF_Ret
        dec PCur+P_FISH
        dec PTgt+P_FISH
        lda #20                 ; the next one a little later
        sta FishGap
        inc FishT
        ldy #84
        lda #0
LF_Clr: sta Player2+HORIZON,y
        sta Player3+HORIZON,y
        dey
        bne LF_Clr
        lda FishN               ; now here, now there
        eor #1
        sta FishN
        tax
        lda RANDOM
        and #15
        clc
        adc LF_X0,x
        sta FishX
        lda LF_Line,x
        sta FishTop
        lda #4
        ldx #0
        jmp LF_Splash
LF_Run: ldy FishTop             ; wipe
        ldx #FISH_H
        lda #0
LF_W:   sta Player2,y
        sta Player3,y
        iny
        dex
        bne LF_W
        inc FishT
        lda FishT
        cmp #96
        bcs LF_End
        cmp #FISH_DIVE
        bne LF_Air
        lda #12
        ldx #46                 ; where its nose is now
        jsr LF_Splash
        lda FishT
LF_Air: lsr
        tay
        ldx FishN
        lda LF_Line,x
        sec
        sbc FishArc,y
        sta FishTop
        lda LF_Line,x           ; what is below the surface does not show
        sec
        sbc FishTop
        cmp #FISH_H
        bcc LF_Cut
        lda #FISH_H
LF_Cut: sta VTmp
        tya
        clc
        adc FishX
        sta WatHP
        sta WatHP+1
        ldx DawnAt              ; darker by night
        lda LF_Back,x
        clc
        adc HueOfs
        sta WatCol
        lda LF_Bely,x
        sta WatCol+1
        lda #1
        sta WatSz
        ldx LF_Pose,y
        lda LF_AL,x
        sta LF_PA+1
        lda LF_AH,x
        sta LF_PA+2
        lda LF_BL,x
        sta LF_PB+1
        lda LF_BH,x
        sta LF_PB+2
        ldy FishTop
        ldx #0
LF_D:   cpx VTmp
        bcs LF_Dn
LF_PA:  lda $FFFF,x             ; patched
        sta Player2,y
LF_PB:  lda $FFFF,x             ; patched
        sta Player3,y
        iny
        inx
        bne LF_D                ; always
LF_Dn:  rts
LF_End: lda #0
        sta FishT
        rts
; A = sound, X = how far from where it leaped
LF_Splash:
        sta FishSn
        txa
        clc
        adc FishX
        sec
        sbc #40                 ; its middle, colour clocks to water pixels
        lsr
        sta SpX
        ldx FishN
        lda LF_Row,x
        sta SpRow
        lda #2
        sta SpReq
        rts
LF_X0:  .byte 54,128
LF_Line:                        ; where they leave the water, and its row there
        .byte HORIZON+60,HORIZON+46
LF_Row: .byte 27,24
LF_Pose:
    I .= 0
    .REPT 48
        .BYTE I/10
        I .= I+1
    .ENDR
; LF_AL to LF_BH, where the attitudes are, is in stage.asm: there was room
LF_Back: .byte $26,$28          ; back and tail, by night and by day
LF_Bely: .byte $0A,$0E          ; the belly.  The flank is both: $2E
FlyPix: .byte $80,$40,$20,$10,$08,$04,$02,$01   ; one pixel, for the sparks
