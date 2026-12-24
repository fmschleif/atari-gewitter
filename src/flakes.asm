; ====================================================================
; flakes.asm - what winter does with the players' registers
; ====================================================================
; From SunRegs: where the four are, and white as the stars.
WinterRegs:
        ldx #0
WR_FP:  lda FlkX,x
        sta LowHP,x
        sta HPOSP0,x
        ldy #1
        jsr WR_Size
        cpx #4
        bne WR_FP
        lda SkyCols+4
        ldx #SKY_ROWS-1
WR_FC:  sta LogoTab,x
        dex
        bpl WR_FC
        jsr WR_Top
        jsr DawnWater
        lda SkSeg
        bne WR_Sk
        lda #1
        sta WatSz
        sta DA_Sz+1
        lda #$74
        sta DH_Pri+1
        lda FlkX+1              ; and others over the lake
        sta GlintX
        lda FlkX
        sta GlintX+1
        lda FlkX+3
        sta WatHP
        lda FlkX+2
        sta WatHP+1
        lda LogoTab
        sta GlintCol
        sta WatCol
        sta WatCol+1
        rts
WR_Sk:  lda #$51                ; the skater: all four
        sta DH_Pri+1
        lda SkHi
        sta GlintX
        sta WatHP
        clc
        adc #8
        sta GlintX+1
        sta WatHP+1
        lda #0
        sta DA_Sz+1
        sta WatSz
        lda #$38
        clc
        adc HueOfs
        sta GlintCol
        lda #$2E
        clc
        adc HueOfs
        sta WatCol
        sta WatCol+1
        rts
WR_Size:
        pha
        tya
        sta SIZEP0,x
        inx
        pla
        rts
WR_Top: lda LogoTab
        ldx #3
WR_T:   sta COLPM0,x
        dex
        bpl WR_T
        rts
