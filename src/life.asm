; ====================================================================
; life.asm - who else is at the lake.  Vertical blank.
; ====================================================================
; A window on the hill, a character in COLPF3.  Fireflies and a fish: players
; 2 and 3, which nobody needs in the water.  A shooting star: the same two up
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
        ldx #3
LI_F:   lda FlyMin,x
        sta FlyY,x
        lda LI_Ph,x
        sta FlyPh,x
        txa
        sta FlyBit,x
        dex
        bpl LI_F
        lda #66
        sta FlyX
        lda #182
        sta FlyX+1
        rts
LI_Ph:  .byte 0,90,150,210

LifeTick:
        inc LifeCnt
; --- the window: a candle ---
        lda PCur+P_WIN
        beq LT_Win
        lda RANDOM
        and #15
        bne LT_Fly              ; as it was
        lda RANDOM
        and #2
        ora #$18
        clc
        adc HueOfs
LT_Win: sta WinCol
; --- fireflies: one of four each frame ---
LT_Fly: lda LifeCnt
        and #3
        tax
        lsr
        tay                     ; its player
        lda FishT
        ora FishT+1
        ora PlMode
        beq LT_Mine
        jmp LT_Shot             ; the fish have both
LT_Mine:
        lda #0
        jsr PutFly
        lda PCur+P_FLIES
        bne LT_NoHd
        jmp LT_Hide
LT_NoHd:
        lda RANDOM              ; wander
        and #7
        cmp #1
        beq LT_Up
        bcs LT_NoY
        lda FlyY,x
        cmp FlyMin,x
        beq LT_NoY
        dec FlyY,x
        bne LT_NoY              ; always
LT_Up:  lda FlyY,x
        cmp FlyMax,x
        beq LT_NoY
        inc FlyY,x
LT_NoY: lda RANDOM
        and #31
        cmp #2
        bcs LT_NoB
        adc FlyBit,x            ; 0 or 1
        and #7
        sta FlyBit,x
LT_NoB: cpx #1
        beq LT_X
        cpx #3
        bne LT_NoX
LT_X:   lda RANDOM
        and #15
        cmp #2
        bcs LT_NoX
        asl
        adc #$FF                ; -1 or +1
        clc
        adc FlyX,y
        cmp #54
        bcc LT_NoX
        cmp #194
        bcs LT_NoX
        sta FlyX,y
LT_NoX: lda FlyX,y
        sta WatHP,y
        inc FlyPh,x             ; glow, and dark for a while
        lda FlyPh,x
        and #$7F
        cmp #72
        bcs LT_Shot
        lsr
        lsr
        lsr
        sty VTmp2
        tay
        lda FlyGlow,y
        clc
        adc HueOfs
        ldy VTmp2
        sta WatCol,y
        ldy FlyBit,x
        lda FlyPix,y
        ldy VTmp2
        jsr PutFly
        jmp LT_Shot
LT_Hide:
        sta WatHP,y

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

; --- fish: two at most, each a player at double width ---
LT_Fish:
        lda FishGap
        beq LF_May
        dec FishGap
        jmp LF_Both
LF_May: lda PCur+P_FISH
        beq LF_Both
        ldx #0
        lda FishT
        beq LF_New
        inx
        lda FishT+1
        bne LF_Both
LF_New: dec PCur+P_FISH
        dec PTgt+P_FISH
        lda #30                 ; the next one a little later
        sta FishGap
        inc FishT,x
        txa
        clc
        adc #>Player2
        sta VPtr+1
        lda #HORIZON
        sta VPtr
        ldy #84                 ; fireflies out of the way
        lda #0
LF_Clr: sta (VPtr),y
        dey
        bne LF_Clr
        lda RANDOM
        and #15
        adc LF_X0,x
        sta FishX,x
        lda LF_Line,x
        sta FishTop,x
        jsr LF_Splash
LF_Both:
        ldx #0
        jsr OneFish
        ldx #1
        jsr OneFish
        lda FishT
        ora FishT+1
        beq LF_Sz
        lda #1
LF_Sz:  ldx PlMode              ; winter has them, see flakes.asm
        bne LF_Ret
        sta WatSz
LF_Ret: rts

OneFish:
        lda FishT,x
        beq LF_Ret
        txa
        clc
        adc #>Player2
        sta VPtr+1
        lda FishTop,x           ; wipe
        sta VPtr
        ldy #FISH_H-1
        lda #0
LF_W:   sta (VPtr),y
        dey
        bpl LF_W
        inc FishT,x
        lda FishT,x
        cmp #96
        bcs LF_End
        lsr
        tay
        lda LF_Line,x
        sec
        sbc FishArc,y
        sta FishTop,x
        sta VPtr
        lda LF_Pose,y
        sta LF_Pix+1            ; FishPix is anywhere, so add
        tya
        clc
        adc FishX,x
        sta WatHP,x
        lda DawnAt              ; silver by night, gold by day
        beq LF_Silv
        lda #$2A
        clc
        adc HueOfs
        bne LF_Col              ; always
LF_Silv:
        lda #$0C
LF_Col: sta WatCol,x
        lda LF_Pix+1
        clc
        adc #<FishPix
        sta LF_Pix+1
        lda #0
        adc #>FishPix
        sta LF_Pix+2
        lda LF_Line,x           ; what is below the surface does not show
        sec
        sbc FishTop,x
        beq LF_Ret
        cmp #FISH_H
        bcc LF_Cut
        lda #FISH_H
LF_Cut: tay
        dey
LF_Pix: lda FishPix,y           ; patched
        sta (VPtr),y
        dey
        bpl LF_Pix
        rts
LF_End: lda #0
        sta FishT,x
        sta WatHP,x
        lda FishX,x
        clc
        adc #48
        sta FishX,x
LF_Splash:
        lda FishX,x
        sec
        sbc #40                 ; its middle, colour clocks to water pixels
        lsr
        sta SpX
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
        .BYTE I/10*FISH_H
        I .= I+1
    .ENDR

; A = pixels, X = firefly, Y = its player, 0 or 1.  Two scanlines.
PutFly:
        cpy #0
        bne PF_3
        ldy FlyY,x
        sta Player2,y
        sta Player2+1,y
        ldy #0
        rts
PF_3:   ldy FlyY,x
        sta Player3,y
        sta Player3+1,y
        ldy #1
        rts
FlyMin: .byte HORIZON+14,HORIZON+46,HORIZON+20,HORIZON+50
FlyMax: .byte HORIZON+38,HORIZON+80,HORIZON+42,HORIZON+82
FlyPix: .byte $80,$40,$20,$10,$08,$04,$02,$01
FlyGlow:
        .byte $C4,$C8,$DA,$DC,$DE,$DC,$DA,$C8,$C4
