; ====================================================================
; once.asm - run once at the start, where it is loaded: in the upper part of what
; BuildDropTabs then fills
; ====================================================================
        .BANK
        *= ONCEBASE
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

; Once, at the start: 3x + 2 (h(3x+9y) + h(5y+40)), h the same half sine
BuildBanks:
        ldx #0                  ; the row
BB_Row: txa
        clc
        adc #>DistX
        sta BB_St+2
        stx TmpLo
        txa
        asl
        asl
        adc TmpLo
        adc #40
        and #127
        tay
        lda SinScaled512,y
        sta TmpHi               ; h(5y+40)
        lda #0
        sta TmpM                ; x
BB_Px:  lda TmpM
        asl
        adc TmpM
        ldy TmpLo
        clc
        adc BB_9,y
        and #127
        tay
        lda SinScaled512,y
        clc
        adc TmpHi
        asl                     ; 2 (h + h) + 3x
        adc TmpM
        adc TmpM
        clc
        adc TmpM
        pha
        lda TmpM                ; pixel 2n+1 is 40 further on
        lsr
        bcc BB_Ev
        adc #BANK_O-BANK_E-1
BB_Ev:  adc #BANK_E
        tay
        pla
BB_St:  sta $FF00,y             ; patched
        inc TmpM
        lda TmpM
        cmp #80
        beq BB_Nx
        jmp BB_Px
BB_Nx:  inx
        cpx #BANK_ROWS
        beq BB_Ret
        jmp BB_Row
BB_Ret: rts
BB_9:
    I .= 0
    .REPT BANK_ROWS
        .BYTE [I*9]&127
        I .= I+1
    .ENDR
        .if * > DROPTABB+8*512
        .error "once.asm is too long"
        .endif
