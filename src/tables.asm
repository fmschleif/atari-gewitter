; ====================================================================
; tables.asm
; ====================================================================
; One-time table construction at start-up.
;
; Everything a run-time loop would otherwise have to compute. The pixel loop is
; 92% of the frame, so anything that can be a table is one.
; ====================================================================

; ==================================================
; One-time table construction
; ==================================================
; dy for the two fixed wave centres is a pure function of the screen row,
; so both DistX page numbers are tabulated here rather than recomputed in
; the row loop.
BuildDyTabs:
        ldx #0
BDY_L:
        lda VyDistTab,x
        sec
        sbc #40
        bcs BDY_0P
        eor #$FF
        adc #1
BDY_0P:
        lsr
        lsr
        clc
        adc #>DistX
        sta Dy0Page,x
        lda VyDistTab,x
        sec
        sbc #96
        bcs BDY_1P
        eor #$FF
        adc #1
BDY_1P:
        lsr
        lsr
        clc
        adc #>DistX
        sta Dy1Page,x
        inx
        cpx #WATER_H
        bne BDY_L
        rts

BuildFoldTabs:
        ldx #0
BFT_L:
        txa
        asl
        jsr FoldK
        sta FoldE,x
        txa
        asl
        clc
        adc #1
        jsr FoldK
        sta FoldO,x
        inx
        cpx #80
        bne BFT_L
        rts

FoldK:
        sec
        sbc #80
        bcs FK_Pos
        eor #$FF
        adc #1
FK_Pos:
        cmp #41
        bcc FK_Done
        eor #$FF
        clc
        adc #81
FK_Done:
        rts

BuildDistX:
        lda #0
        sta DyCnt
BDX_Row:
        ldx DyCnt
        lda DistRowLoTab,x
        sta SrcPtr
        lda DistRowHiTab,x
        sta SrcPtr+1
        txa
        clc
        adc #>DistX
        sta BDX_StE+2
        sta BDX_StO+2
        lda #0
        sta BDX_StE+1
        lda #80
        sta BDX_StO+1
        ldx #0
BDX_Col:
        ldy FoldE,x
        lda (SrcPtr),y
BDX_StE:
        sta $FFFF,x
        ldy FoldO,x
        lda (SrcPtr),y
BDX_StO:
        sta $FFFF,x
        inx
        cpx #80
        bne BDX_Col
        inc DyCnt
        lda DyCnt
        cmp #32
        bne BDX_Row
        rts

InitSin512:
        ldx #0
IS_L:
        lda SinScaled,x
        sta SinScaled512,x
        sta SinScaled512+256,x
        inx
        bne IS_L
        rts

; 8 levels of 256 -> 8 page-aligned 512-byte copies
BuildDropTabs:
        lda #0
        sta DyCnt
BDT_L:
        ldx DyCnt
        lda #0
        sta SrcPtr
        sta BDT_S1+1
        sta BDT_S2+1
        txa
        clc
        adc #>DropWave
        sta SrcPtr+1
        txa
        asl
        clc
        adc #>DropTabs
        sta BDT_S1+2
        clc
        adc #1
        sta BDT_S2+2
        ldy #0
BDT_C:
        lda (SrcPtr),y
BDT_S1:
        sta $FF00,y
BDT_S2:
        sta $FF00,y
        iny
        bne BDT_C
        inc DyCnt
        lda DyCnt
        cmp #8
        bne BDT_L
        rts

; Eight wave heights from the one sine: 32 + (s-32)*k/8, k = 0..7.  Height 8
; is SinScaled512 itself.  Overwrites the sources of DistX and DropTabs.
BuildWaves:
        lda #0
        sta DyCnt               ; k
BW_K:   lda DyCnt
        asl
        adc #>WaveTabs
        sta BW_S1+2
        sta BW_S2+2
        inc BW_S2+2
        ldx #0
BW_X:   lda #0
        sta TmpLo
        sta TmpHi
        ldy #7                  ; eight terms: k of them s, the rest 32
BW_A:   lda #32
        cpy DyCnt
        bcs BW_B
        lda SinScaled512,x
BW_B:   clc
        adc TmpLo
        sta TmpLo
        bcc BW_C
        inc TmpHi
BW_C:   dey
        bpl BW_A
        lsr TmpHi
        ror TmpLo
        lsr TmpHi
        ror TmpLo
        lsr TmpHi
        ror TmpLo
        lda TmpLo
BW_S1:  sta $FF00,x
BW_S2:  sta $FF00,x
        inx
        bne BW_X
        inc DyCnt
        lda DyCnt
        cmp #8
        bne BW_K
        rts

; The water's brightness.  Four tables, one for each pixel of the 2x2 dither;
; they round up from 0, 4, 8 and 12 sixteenths of a shade.  P_DIM counts in
; quarters of a shade, and darkening by a quarter is the same as taking a
; whole shade from the one table that rounds up most.  So a step of a fade is
; one table, 4000 cycles, and four times finer than GTIA's 16 brightnesses.
BuildShade:                     ; A = P_DIM: all four
        sta ShadeAt
        ldx #3
BQ_L:   jsr ShadeCell
        dex
        bpl BQ_L
        rts

FadeShade:                      ; once a pass: one quarter nearer
        lda ShadeAt
        cmp PCur+P_DIM
        beq FQ_Ret
        bcs FQ_Dn
        inc ShadeAt             ; the table is minus the larger of the old
        lda ShadeAt             ; and the new value, modulo 4
FQ_Dn:  bcc FQ_Up
        dec ShadeAt
FQ_Up:  eor #$FF
        clc
        adc #1
        and #3
        tax
; X = table 0..3, ShadeAt = the brightness; keeps X
ShadeCell:
        stx CellNo
        txa
        clc
        adc ShadeAt
        lsr
        lsr
        sta TmpM                ; whole shades to take off
        lda CellPage,x
        sta CJ_St+2
        ldy CellRun,x
        lda #0
        sta CellLum
        ldx #0
CJ_Run: lda CellLum
        sec
        sbc TmpM
        bcs CJ_Pos
        lda #0
CJ_Pos: sta CellVal
        lda CellNo              ; 0 and 3 are left-hand pixels: high nibble
        beq CJ_Hi
        cmp #3
        bne CJ_Lo
CJ_Hi:  asl CellVal
        asl CellVal
        asl CellVal
        asl CellVal
CJ_Lo:  lda CellVal
CJ_St:  sta ShadeHi,x           ; page patched
        inx
        beq CJ_End
        dey
        bne CJ_St
        ldy #16
        lda CellLum
        cmp #15
        bcs CJ_Run
        inc CellLum
        bne CJ_Run              ; always
CJ_End: ldx CellNo
        ldy CellSat,x           ; and what a sum beyond 255 gives
        sta SatVal,y
FQ_Ret: rts
CellPage: .byte >ShadeHi, >ShadeLo1, >ShadeLo, >ShadeHi1
CellRun:  .byte 16,12,8,4
CellSat:  .byte 0,3,2,1         ; left even row, left odd, right even, right odd

; drop table high bytes, level k -> DROPTABB + k*512
AmpHiTab:
    I .= 0
    .REPT 8
        .BYTE (DropTabs+I*512)/HI
        I .= I+1
    .ENDR

Wrap80:
        cmp #80
        bcc W80_Done
        sec
        sbc #80
        cmp #80
        bcc W80_Done
        sec
        sbc #80
        cmp #80
        bcc W80_Done
        sec
        sbc #80
W80_Done:
        rts

CalcOff:
        lsr
        sta TmpM
        bcs CO_Odd
        lda #40
        sec
        sbc TmpM
        sta OffE
        clc
        adc #80
        sta OffO
        rts
CO_Odd:
        lda #39
        sec
        sbc TmpM
        sta TmpH
        clc
        adc #80
        sta OffE
        lda TmpH
        clc
        adc #1
        sta OffO
        rts

