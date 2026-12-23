; ====================================================================
; skatetab.asm - what the skater does.  Frames, speed across and down in 1/128
; a frame, and which four poses.  And the routines there was no room for below.
; ====================================================================
SK_LEFT      = 0                ; strides
SK_LEFTA     = 4                ; arabesque
SK_RIGHT     = 8
SK_RIGHTA    = 12
SK_STAND     = 16               ; from here on four times as fast
SK_SPIN      = 16
SK_TURN      = 20
SK_ARMS      = 24
SK_BOW       = 28
SkTab:  .byte 240,$C0,6,   SK_LEFT
        .byte  90,$D8,0,   SK_LEFTA
        .byte  20,0,  0,   SK_STAND
        .byte 128,50, 8,   SK_RIGHT
        .byte 240,0,  0,   SK_TURN
        .byte  50,0,  0,   SK_ARMS
        .byte 110,50, $F4, SK_RIGHTA
        .byte  20,0,  0,   SK_STAND
        .byte 128,$C8,$F6, SK_LEFT
        .byte 160,0,  0,   SK_TURN
        .byte  30,0,  0,   SK_ARMS
        .byte  80,0,  0,   SK_BOW
        .byte 220,66, 2,   SK_RIGHT
        .byte 0
SkAnim: .byte 0,0,1,1, 2,2,2,2, 3,3,4,4, 5,5,5,5
        .byte 6,6,6,6, 6,7,8,9, 11,11,11,11, 10,10,10,10
SkPoLo:                         ; less one, because Y starts at 1
    I .= 0
    .REPT SKATE_N
        .BYTE (SkatePix-1+I*SKATE_H*4)&LO
        I .= I+1
    .ENDR
SkPoHi:
    I .= 0
    .REPT SKATE_N
        .BYTE (SkatePix-1+I*SKATE_H*4)/HI
        I .= I+1
    .ENDR

; A = signed speed in 1/128 a frame; X = 0 across, 1 down
SK_Move:
        ldy #0
        asl
        bcc SM_P
        dey
SM_P:   clc
        adc SkLo,x
        sta SkLo,x
        tya
        adc SkHi,x
        sta SkHi,x
        rts

; Main loop: from where the track ends to where she is.
SkTrack:
        lda SkSeg
        beq ST_Rt
        lda SkHi
        sec
        sbc #40                 ; under the middle of her
        lsr
        cmp #80
        bcs ST_Rt
        sta TmpLo
        lda SkHi+1
        clc
        adc #SKATE_H-1-HORIZON
        ldx #$FF                ; scanline -> row
        sec
ST_Row: inx
        sbc RowRep,x
        bcs ST_Row
        lda #9                  ; a shade paler, no more: a row is up to 6 lines
        sta TmpM
ST_Lp:  txa
        tay
        lda TrkX
        jsr PlotWaterPx
        lda TrkX
        cmp TmpLo
        beq ST_Rt
        bcs ST_Le
        inc TrkX
        bne ST_Lp               ; always
ST_Le:  dec TrkX
        jmp ST_Lp
ST_Rt:  rts

; Start: her pictures are loaded where the water will be.
SkateIn:
        ldx #>[SKATE_N*SKATE_H*4+255]
        ldy #0
SI_L:   lda WATERBASE,y
        sta SkatePix,y
        iny
        bne SI_L
        inc SI_L+2
        inc SI_L+5
        dex
        bne SI_L
        rts
