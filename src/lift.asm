; ====================================================================
; lift.asm - the mist rises from the lake in front of the hills
; ====================================================================
; Above the lake is no GTIA 9, but the sky is characters.  While there is mist, 36 cells
; of its two lowest rows, on either side of the Fuji, have glyphs of their own: the hills
; as ever, and over them mist in COLPF1, dithered towards its upper edge.  How high it stands
; is read from the same bank, at the same place and time, as the first row of the water:
; where that is thick it rises.  The interrupts give each scanline its brightness, DF_Fog.
;
; Glyphs: from LIFT_GLYPH to the last.  Eight are free, 12 are the background rain, which in
; fine weather is blank cells, and 16 are drops, kept where the cranes will keep theirs.
; ====================================================================
LIFT_GLYPH   = 92
LIFT_FONT    = SkyFont+LIFT_GLYPH*8
LIFT_DROPS   = SkyFont+RAIN_GLYPH*8
LIFT_ROW     = [SKY_ROWS-2]*40
LIFT_N       = 36
LIFT_ON      = 80               ; from this P_MIST on,
LIFT_OFF     = 64               ; and down to this

; Main loop
FogLift:
        lda PCur+P_MIST
        ldx FogLf
        beq FO_Off
        cmp #LIFT_OFF
        bcc FO_End
        jmp FO_Nine             ; a quarter of the cells each time
FO_Off: cmp #LIFT_ON
        bcc FO_Ret
        lda PCur+P_RAIN         ; somebody makes rain by hand: not today
        bne FO_Ret
        inc FogLf
        ldx #127
FO_Kp:  lda LIFT_DROPS,x
        sta BirdKeep,x
        dex
        bpl FO_Kp
        ldx #180                ; the background rain's cells: blank ones
FO_Cl:  lda SkyBuf-1,x
        jsr FO_Zero
        sta SkyBuf-1,x
        lda SkyBuf+179,x
        jsr FO_Zero
        sta SkyBuf+179,x
        dex
        bne FO_Cl
        jsr FO_Nine
        jsr FO_Nine
        jsr FO_Nine
        jsr FO_Nine
        ldx #LIFT_N-1
FO_Mp:  ldy LiftCell,x
        lda SkyMap+LIFT_ROW,y
        and #$80                ; the window
        sta TmpM
        txa
        clc
        adc #LIFT_GLYPH
        ora TmpM
        sta SkyBuf+LIFT_ROW,y
        dex
        bpl FO_Mp
FO_Ret: rts
FO_Zero:
        cmp #STRIP_GLYPH
        bcc FO_Ret
        cmp #STRIP_GLYPH+STRIPS*3
        bcs FO_Ret
        lda #0
        rts
FO_End: dec FogLf               ; all as it was
        jsr FO_Rst
        ldx #180
FO_St:  lda SkyBuf-1,x
        bne FO_S1
        lda SkyMap-1,x
        cmp #STRIP_GLYPH        ; not the stars, it is day
        bcc FO_S1
        sta SkyBuf-1,x
FO_S1:  lda SkyBuf+179,x
        bne FO_S2
        lda SkyMap+179,x
        cmp #STRIP_GLYPH
        bcc FO_S2
        sta SkyBuf+179,x
FO_S2:  dex
        bne FO_St
        rts

FO_Nine:
        lda #178                ; thinner mist, lower banks
        sec
        sbc PCur+P_MIST
        lsr
        lsr
        lsr
        lsr
        sta TmpX
        lda #LIFT_N/4
        sta TmpHi
FC_Cell:
        ldx LfAt
        txa                     ; its glyph
        clc
        adc #LIFT_GLYPH
        asl
        rol FC_D+2
        asl
        rol FC_D+2
        asl
        rol FC_D+2
        sta FC_D+1
        lda FC_D+2
        and #3
        ora #>SkyFont
        sta FC_D+2
        ldy LiftCell,x
        lda SkyMap+LIFT_ROW,y   ; and the hill's, one of the first 64
        and #$7F
        asl
        asl
        asl
        sta FC_O+1
        lda #>SkyFont
        adc #0
        sta FC_O+2
        cpy #40                 ; the column
        tya
        bcc FC_Up
        sbc #40
FC_Up:  tay
        lda DistX+BANK_O,y      ; the bank's phase at the odd pixel of the water
        pha
        lda DistX+BANK_E,y      ; and at the even one
        jsr LiftH
        sta FC_L+1
        pla
        jsr LiftH
        sta FC_R+1
        ldx #7
FC_Ln:
FC_L:   lda LiftPat,x           ; patched
        and #$F0
        sta TmpM
FC_R:   lda LiftPat,x           ; patched
        and #$0F
        ora TmpM
        tay
        eor #$FF
FC_O:   and SkyFont,x           ; patched
        sta TmpM
        tya
        and #$AA                ; COLPF1
        ora TmpM
FC_D:   sta $FFFF,x             ; patched
        dex
        bpl FC_Ln
        inc LfAt
        lda LfAt
        cmp #LIFT_N
        bcc FC_Nx
        lda #0
        sta LfAt
FC_Nx:
        dec TmpHi
        beq FC_Rt
        jmp FC_Cell
FC_Rt:  rts
; A = phase, X = cell -> A = low byte of its column of LiftPat
LiftH:  clc
        adc SlowTime
        tay
        lda WaveTabs,y
        sec
        sbc #BANK_LOW           ; 0..95, times 3/16
        lsr
        lsr
        lsr
        sta TmpM
        lsr
        adc TmpM
        sec
        sbc TmpX
        bcs LH_Up
        lda #0
LH_Up:  cmp LiftCap,x
        bcc LH_Cap
        lda LiftCap,x
LH_Cap: cpx #12                 ; the upper row begins 8 scanlines up
        bcs LH_Low
        sbc #7                  ; (carry clear: one more)
        bcs LH_Low
        lda #0
LH_Low: cmp #13                 ; all mist
        bcc LH_In
        lda #12
LH_In:  tay
        lsr
        tya
        bcc LH_Ev
        adc #19                 ; + carry: the other half
LH_Ev:  clc
        adc #<LiftPat
        rts
