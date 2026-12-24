; ====================================================================
; display.asm - the display list and the interrupts that split it
; ====================================================================
;    4 rows ANTIC 4, scrolled   clouds, own character set
;    9 rows ANTIC 4             stars, hills, rain
;   88 lines ANTIC F + GTIA 9   water, 32 rows stretched
;
; An interrupt takes effect on the line AFTER the one it sits on.
;
; The interrupts hand over to each other through VDSLST:
;   DLI_Top (rows 0-2)  ->  DLI_Split (3)  ->  DLI_Low (4-11)
;   ->  DLI_Horizon (12)  ->  WatVec, on one line inside the water
; While lightning or the rainbow is on, DLI_Split does not hand over but
; stays in a loop down to the horizon.
; ====================================================================
DL_WATER     = DList+3+CLOUD_ROWS*3+3+SKY_ROWS-1

BuildDList:
        ldx #2
        lda #$70
BD_Bl:  sta DList,x
        dex
        bpl BD_Bl
        ldx #0
        ldy #0
BD_Cl:  lda #$D4                ; ANTIC 4 + LMS + HSCROL + interrupt
        sta DList+3,x
        lda #0
        sta DList+4,x
        tya
        clc
        adc #>CloudMap
        sta DList+5,x
        inx
        inx
        inx
        iny
        cpy #CLOUD_ROWS
        bne BD_Cl
        lda #$C4
        sta DList+3+CLOUD_ROWS*3
        lda #<SkyBuf
        sta DList+4+CLOUD_ROWS*3
        lda #>SkyBuf
        sta DList+5+CLOUD_ROWS*3
        ldx #SKY_ROWS-2
        lda #$84
BD_Sk:  sta DList+6+CLOUD_ROWS*3,x
        dex
        bpl BD_Sk

        lda #<DL_WATER
        sta DLPtr
        lda #>DL_WATER
        sta DLPtr+1
        ldx #0
BD_Row: lda RowRep,x
        sta RepCnt
BD_Rep: ldy #0
        lda #$4F
        sta (DLPtr),y
        iny
        lda ScrLoTab,x
        sta (DLPtr),y
        iny
        lda ScrHiTab,x
        sta (DLPtr),y
        clc
        lda DLPtr
        adc #3
        sta DLPtr
        bcc BD_NC
        inc DLPtr+1
BD_NC:  dec RepCnt
        bne BD_Rep
        inx
        cpx #WATER_H
        bne BD_Row
        ldy #0
        lda #$41
        sta (DLPtr),y
        iny
        lda #<DList
        sta (DLPtr),y
        iny
        lda #>DList
        sta (DLPtr),y
        rts

; Perspective: sharp at the horizon, stretched under the viewer's nose.
; The sum must be WATER_SCAN; tools/test_demo.py checks it.
RowRep: .byte 1,1,1,1,1,1,1,1,1,1
        .byte 2,2,2,2,2,2,2,2
        .byte 3,3,3,3,3,3
        .byte 5,5,5,5,6,6,6,6

; --------------------------------------------------------------------
DLI_Top:
        pha                     ; a scrolled row's DMA leaves so little time
        lda TopNext             ; that the colour has to lie ready
        sta WSYNC
        sta COLBK
        txa
        pha
        ldx DliIdx
        inx
        stx DliIdx
        lda SkyTab+1,x
        sta TopNext
        cpx #CLOUD_ROWS-1
        bne DT_X
        lda #<DLI_Split
        sta VDSLST
        lda #>DLI_Split
        sta VDSLST+1
DT_X:   lda DithOff             ; as DLI_Soft, but 73 to 84 cycles after the
        bne DF_X                ; first WSYNC: that is in the third line, so
        lda RowLen,x            ; begin with the fourth
        beq DF_X
        tya
        pha
        ldy RowLine,x
        lda RowLen,x
        tax
        dex
        beq DF_Y
        iny
        bne DF_L                ; always
; The rest of the row, if an edge of the sky runs through it.  X = the row.
; We get here on its first or second line, so the next WSYNC is in the second
; and sets the third.  The last one may be the line of the next interrupt;
; that then interrupts this one, which has nothing left to do but leave.
DLI_Soft:
        lda DithOff
        bne DF_X
DF_Mist: cpx #$FF               ; patched: FogRow.  Not a cycle more up to the
        bcs DF_Fog              ; WSYNC: one line late, and the last colour of the
        tya                     ; sky lands in the water
        pha
        lda RowLen,x
        beq DF_Y
        ldy RowLine,x
        tax
DF_L:   lda LineCol,y
        sta WSYNC
        sta COLBK
        iny
        dex
        bne DF_L
DF_Y:   pla
        tay
DF_X:   pla
        tax
        pla
        rti
; In mist: all of the row, and the hills' colour as well
DF_Fog: tya
        pha
        ldy RowLine,x
DF_FL:  lda LineCol,y
        ldx FogLn-SKY_OFS-FOG_ROW*8,y
        sta WSYNC
        sta COLBK
        stx COLPF0
        txa                     ; mist in front of them, see lift.asm
        adc #5                  ; + carry, set all the way
        sta COLPF1
        iny
        tya
        and #7
        bne DF_FL
        beq DF_Y                ; always
RowLine:
    I .= 0
    .REPT ALL_ROWS
        .BYTE SKY_OFS+I*8+2
        I .= I+1
    .ENDR

; End of the clouds: the other character set, the hills' colours, and the
; players move from the moon to the Fuji.
DLI_Split:
        pha                     ; as little as possible before the WSYNC: a
        lda #>SkyFont           ; scrolled row's DMA is the heaviest there is
        sta WSYNC
        sta CHBASE              ; before ANTIC reads the first glyph
        lda #$14                ; and no more GTIA 9, if there was
        sta PRIOR
        lda SkyTab+CLOUD_ROWS
        sta COLBK
        txa
        pha
        lda LowHP
        sta HPOSP0
        lda LowHP+1
        sta HPOSP1
        lda LowHP+2
        sta HPOSP2
        lda LowHP+3
        sta HPOSP3
        lda SkyCols+3
        sta COLPF0
        lda SkyCols+4
        sta COLPF1
        lda RimRow
        sta COLPF2
        lda LogoTab
        sta COLPM0
        sta COLPM1
        sta COLPM2
        sta COLPM3
        lda #CLOUD_ROWS
        sta DliIdx
        lda Kernel
        bne DS_Kernel
        lda StarSt
        bne DS_Gild
        lda #<DLI_Low
        sta VDSLST
        lda #>DLI_Low
        sta VDSLST+1
        lda DithOff
        bne DS_X
        lda RowLen+CLOUD_ROWS
        cmp #4
        bcc DS_X
        sbc #3                  ; all this took a while: from the sixth line
        tax
        tya
        pha
DS_W:   lda VCOUNT
        cmp #SKYV0+2
        bcc DS_W
        ldy #SKY_OFS+CLOUD_ROWS*8+5
        jmp DF_L
DS_X:   pla
        tax
        pla
        rti
DS_Gild:
        jmp QK_Kernel

; Steered by VCOUNT, not by counting lines: a character row's first line
; leaves the CPU almost no time, and a loop that counts would lose step.
; Lightning may shear by a line; it may not drift.
DS_Kernel:
        lda #$40                ; our own rows would interrupt us
        sta NMIEN
        tya
        pha
DK_L:   ldx VCOUNT
        cpx #SKYV1
        bcs DK_End
        ldy BoltLit
        beq DK_NoB
        lda Bolt0-SKYV0,x
        sta HPOSM0
        lda Bolt1-SKYV0,x
        sta HPOSM1
        lda Bolt2-SKYV0,x
        sta HPOSM2
        lda Bolt3-SKYV0,x
        sta HPOSM3
DK_NoB: ldy RowOfV-SKYV0,x
        lda SkyTab,y
        sta COLBK
        txa
        asl
        asl
        clc
        adc RainPh
        and RainMask            ; rainbow, or...
        ora KernCol             ; ...one colour; black makes an outline
        sta COLPM0
        sta COLPM1
        sta COLPM2
        sta COLPM3
        jmp DK_L
DK_End: lda #0
        sta HPOSM0
        sta HPOSM1
        sta HPOSM2
        sta HPOSM3
        lda #<DLI_Horizon
        sta VDSLST
        lda #>DLI_Horizon
        sta VDSLST+1
        lda #$C0
        sta NMIEN
        pla
        tay
        pla
        tax
        pla
        rti

; VCOUNT -> screen row, for the loop above
RowOfV:
    I .= 0
    .REPT BOLT_N
        .BYTE CLOUD_ROWS+I/4
        I .= I+1
    .ENDR

    .IF [* & $FF] > $80
        *= [* + $FF] & $FF00     ; DLI_Low and DLI_Horizon share a page
    .ENDIF
DLI_Low:
        pha
        txa
        pha
        ldx DliIdx
        lda SkyTab+1,x
        sta WSYNC
        sta COLBK
        lda LogoTab-CLOUD_ROWS+1,x
        sta COLPM0
        sta COLPM1
        sta COLPM2
        sta COLPM3
        lda RimRow-CLOUD_ROWS+1,x
        sta COLPF2
        inx
        cpx #ALL_ROWS-1
        beq DW_Last
        stx DliIdx
        jmp DLI_Soft
DW_Last:
        lda #<DLI_Horizon       ; same page, and the index is done with: every
        sta VDSLST              ; cycle counts if the third line is to be ours
        jmp DLI_Soft

; GTIA 9 on.  From here COLBK is only a hue - and so is COLPF3, because
; GTIA ORs the pixel's brightness into the fifth player's colour.  That is
; what makes the missiles transparent over the water.
;
; This runs on into water line 0, so WatVec's line must be 2 or later.
DLI_Horizon:
        pha                     ; keep this short: with the OS's way in and
        txa                     ; the character row's DMA there are hardly
        pha                     ; forty cycles before the WSYNC is missed
DH_Pri: lda #$74                ; patched: the skater is in front of the glass
        ldx WatHue
        sta WSYNC
        sta PRIOR
        stx COLBK
        lda GlintCol
        sta COLPM0
        sta COLPM1
        lda GlintX
        sta HPOSP0
        lda GlintX+1
        sta HPOSP1
        lda GlassCol
        sta COLPF3
        lda WatVec
        sta VDSLST
        lda WatVec+1
        sta VDSLST+1
        lda WatHP               ; fireflies and fish
        sta HPOSP2
        lda WatHP+1
        sta HPOSP3
        lda WatCol
        sta COLPM2
        lda WatCol+1
        sta COLPM3
        lda WatSz
        sta SIZEP2
        sta SIZEP3
        pla
        tax
        pla
        rti

; The Fuji in glass: three missiles, repositioned every second line.  The
; middle one is the stem, the outer two follow GlassSide or MirrorSide, and
; WobTab bends the whole thing with the swell.
DLI_Glass:
        pha
        txa
        pha
        tya
        pha
        lda GlassSz
        sta SIZEM
        ldy WobPh
GK_X:   ldx #0                  ; patched: what the hills hide is not mirrored
GK_L:   lda WobTab,y
        clc
        adc GlassBase
        sta GC
        clc
GK_Rt:  adc GlassSide,x
        sta GR
        lda GC
        sec
GK_Lt:  sbc GlassSide,x
        sta GL
        sta WSYNC
        lda GC
        sta HPOSM0
        lda GR
        sta HPOSM1
        lda GL
        sta HPOSM2
        iny
        sta WSYNC
        inx
        cpx GlassLen
        bne GK_L
GK_Off: sta WSYNC
        lda #0
        sta HPOSM0
        sta HPOSM1
        sta HPOSM2
        pla
        tay
        pla
        tax
        pla
        rti

; The bolt's reflection: its path read backwards.
DLI_BoltRef:
        pha
        txa
        pha
        tya
        pha
        ldy WobPh
        ldx #BOLT_N-2
BR_L:   lda Bolt0,x
        clc
        adc WobTab,y
        sta WSYNC
        sta HPOSM0
        lda Bolt1,x
        adc WobTab,y
        sta HPOSM1
        iny
        iny
        iny
        sta WSYNC
        dex
        bpl BR_L
        jmp GK_Off
