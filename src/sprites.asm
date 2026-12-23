; ====================================================================
; sprites.asm - the moon, its light on the water, and the Fuji
; ====================================================================
; Who has which hardware, top to bottom:
;
;              clouds          sky               water
;   players    moon (0,1)      Fuji (0-3)        glints (0,1)
;   missiles   -               bolts             glass Fuji / reflections
;
; Rising and setting need no masking.  The playfield has priority, so the
; hills cover whatever is behind them, pixel by pixel.
; ====================================================================
PMInit:
        lda #>PMArea
        sta PMBASE
        lda #3
        sta GRACTL
        ldx #0
        txa
PI_L:   sta Missiles,x
        sta Player0,x
        sta Player1,x
        sta Player2,x
        sta Player3,x
        inx
        bne PI_L
        ldx #7
PI_Z:   sta HPOSP0,x            ; and the four missiles after them
        sta SIZEP0,x            ; SIZEM, GRAFP0-2 too
        dex
        bpl PI_Z
; The missiles are solid all the way down and never touched again.  Whether
; one shows is decided by its position alone: 0 is off the screen.
        ldx #SPLIT_LINE-2
        lda #$FF
PI_M:   sta Missiles,x
        inx
        cpx #HORIZON+WATER_SCAN
        bne PI_M
        rts

SpriteRegs:
        lda MoonNow             ; behind closed cloud there is no moon, and
                                ; its outline must not show in a flash
        sta VTmp
        sta GlintCol
        sta COLPM0
        sta COLPM1
        ldx #0
        ldy #0
        lda VTmp
        beq SR_NoM
        ldx #MOON_X
        ldy #MOON_X+8
SR_NoM: stx HPOSP0
        sty HPOSP1
        stx LowHP               ; below the clouds too, while it rises...
        sty LowHP+1
        lda #0
        sta SIZEP0
        sta SIZEP1
        sta SIZEP2
        sta SIZEP3
        sta LowHP+2
        sta LowHP+3
        lda #MOON_X
        sta GlintX
        lda #MOON_X+8
        sta GlintX+1
        ldx #0                  ; the shooting star, up among the clouds
        ldy #0
        lda ShotT
        beq SR_NoSh
        asl
        asl
        adc #50
        tax
        sbc #7
        tay
SR_NoSh:
        stx HPOSP2
        sty HPOSP3
        lda #$0E
        sta COLPM2
        lda #$06
        sta COLPM3
        lda PlMode
        bne SR_Logo             ; winter
        lda PCur+P_LOGO
        cmp #HIDDEN
        bne SR_Logo
        lda StarSt              ; the constellation needs them as well
        bne SR_Logo
        lda VTmp
        ldx #SKY_ROWS-1
SR_MC:  sta LogoTab,x
        dex
        bpl SR_MC
        bmi SR_Water            ; always

SR_Logo:                        ; ...until the Fuji needs all four
        lda DawnAt
        beq SR_Fuji
        jmp SunRegs
SR_Fuji:
        lda #LOGO_X
        sta LowHP
        lda #LOGO_X+8
        sta LowHP+1
        lda #LOGO_X+16
        sta LowHP+2
        lda #LOGO_X+24
        sta LowHP+3
        lda StarSt
        beq SR_Shn
        ldx #SKY_ROWS-1
SR_St:  lda StarCol,x
        sta LogoTab,x
        dex
        bpl SR_St
        lda GoldV+1             ; the first line is too early for the loop
        sta LogoTab
        lda #$54                ; see gild.asm
        sta SIZEM
        bne SR_Water            ; always
SR_Shn: lda PCur+P_LCOL         ; a sheen that travels down it, no brighter
        asl                     ; than the level allows
        sta VTmp2
        lda WobPh
        lsr
        lsr
        lsr
        sta VTmp
        ldx #SKY_ROWS-1
SR_LC:  txa
        sec
        sbc VTmp
        and #31
        tay
        lda Sheen,y
        cmp VTmp2
        bcc SR_LCd
        lda VTmp2
SR_LCd: ldy VTmp2
        beq SR_LCz
SR_LRd: ora #$30                ; patched by FixHues
SR_LCz: sta LogoTab,x
        dex
        bpl SR_LC
        lda HitT
        beq SR_Water
        jsr GlowCols

; --- which kernel runs in the water, and on what line ---
SR_Water:
        lda DawnAt
        beq SR_Lake
        jmp DawnWater
SR_Lake:
        lda RainMask
        eor #$FF
        and LogoTab
        sta KernCol
        lda #$80
        clc
        adc HueOfs
        ldx Flash
        beq SR_Hue
        lda #0                  ; lightning takes the colour out
SR_Hue: sta WatHue
        lda #$4F
        sta DL_WATER+MIRROR_LINE*3
        sta DL_WATER+GLASS_LINE*3
        lda BoltLit
        beq SR_NoB
        lda #<DLI_BoltRef
        sta WatVec
        lda #>DLI_BoltRef
        sta WatVec+1
        lda #$06
        sta GlassCol
        lda #$CF
        sta DL_WATER+MIRROR_LINE*3
        rts
SR_NoB: lda #<DLI_Glass
        sta WatVec
        lda #>DLI_Glass
        sta WatVec+1
        lda PCur+P_GHUE
        clc
        adc HueOfs
        ldx StarSt
        beq SR_GCo
        ldx Gilt                ; mirrored in gold, to the end
        beq SR_GCo
        lda GoldSeq
        and #$F0
SR_GCo: sta GlassCol
        lda PCur+P_GLASS
        beq SR_Ret
        cmp #1
        bne SR_Big
        lda StarSt              ; as many as are missing, 3/4 scanline each
        beq SR_Mir
        lda #STARS
        sec
        sbc PCur+P_STAR
        lsr
        sta VTmp
        lsr
        clc
        adc VTmp
        bcc SR_Len              ; always
SR_Mir: lda PCur+P_LOGO         ; as far down as the Fuji itself
        sec
        sbc #LOGO_UP
        lsr
SR_Len:
        cmp #MIRROR_N
        bcs SR_Ret
        sta GK_X+1
        lda #LOGO_X+12
        sta GlassBase
        lda #$15                ; three missiles, double width
        sta GlassSz
        lda #MIRROR_N
        sta GlassLen
        lda #<MirrorSide
        ldx #>MirrorSide
        ldy #MIRROR_LINE*3
        bne SR_Set
SR_Big: lda #0
        sta GK_X+1
        lda PCur+P_GX
        sta GlassBase
        lda #$3F                ; quadruple
        sta GlassSz
        lda #GLASS_N
        sta GlassLen
        lda #<GlassSide
        ldx #>GlassSide
        ldy #GLASS_LINE*3
SR_Set: sta GK_Rt+1
        sta GK_Lt+1
        stx GK_Rt+2
        stx GK_Lt+2
        lda #$CF
        sta DL_WATER,y
SR_Ret: rts

; Redraw only when moved.  One step leaves one line behind at either end;
; a jump clears the lot.
DrawMoon:
        lda PCur+P_MOON
        cmp MoonAt
        beq DM_Ret
        tay
        sbc MoonAt              ; carry is whatever; +-2 is near enough
        clc
        adc #2
        cmp #5
        bcc DM_Near
        ldx #TOPLINE
        lda #0
DM_Clr: sta Player0,x
        sta Player1,x
        inx
        cpx #HORIZON
        bne DM_Clr
DM_Near:
        sty MoonAt
        lda #0
        sta Player0-1,y
        sta Player1-1,y
        ldx #0
DM_L:   cpy #HORIZON
        bcs DM_Ret
        lda MoonL,x
        sta Player0,y
        lda MoonR,x
        sta Player1,y
        iny
        inx
        cpx #MOON_H
        bne DM_L
        lda #0
        sta Player0,y
        sta Player1,y
DM_Ret: rts

DrawLogo:
        lda PCur+P_LOGO
        cmp LogoAt
        beq DL_Ret
        tay
        sbc LogoAt
        clc
        adc #2
        cmp #5
        bcc DL_Near
        ldx LogoAt              ; it was not there: nothing to clear
        cpx #HIDDEN
        beq DL_Near
        ldx #SPLIT_LINE+1
        lda #0
DL_Clr: sta Player0,x
        sta Player1,x
        sta Player2,x
        sta Player3,x
        inx
        cpx #HORIZON
        bne DL_Clr
DL_Near:
        sty LogoAt
        lda #0
        sta Player0-1,y
        sta Player1-1,y
        sta Player2-1,y
        sta Player3-1,y
        ldx #0
DL_L:   cpy #HORIZON
        bcs DL_Ret
DL_S0:  lda Logo0,x
        sta Player0,y
DL_S1:  lda Logo1,x
        sta Player1,y
DL_S2:  lda Logo2,x
        sta Player2,y
DL_S3:  lda Logo3,x
        sta Player3,y
        iny
        inx
        cpx #LOGO_H
        bne DL_L
        lda #0
        sta Player0,y
        sta Player1,y
        sta Player2,y
        sta Player3,y
DL_Ret: rts

; Moonlight on the water: dashes that never stay, five rows a frame.
; Narrow at the horizon and scattered nearer.
GLINT_ROWS   = 21
Glints: lda PlMode              ; winter has the players
        bne GN_No
        lda #5
        sta VTmp2
GN_L:   ldx GlintY
        inx
        cpx #GLINT_ROWS
        bcc GN_In
        ldx #0
GN_In:  stx GlintY
        lda PCur+P_MOON         ; none until it is well up
        ldy DawnAt
        beq GN_Moon
        lda PCur+P_LOGO         ; the sun: the same, a little later
        clc
        adc #12
GN_Moon:
        cmp #HORIZON-44
        lda #7                  ; pattern 7 is empty
        bcs GN_Pat
        ldy GlintCol
        beq GN_Pat
        lda RANDOM
        and #7
        ora GlintCls,x
GN_Pat: tay
        txa
        asl
        asl
        tax
        lda GlintL,y
        sta Player0+HORIZON+2,x
        sta Player0+HORIZON+3,x
        lda GlintR,y
        sta Player1+HORIZON+2,x
        sta Player1+HORIZON+3,x
        dec VTmp2
        bne GN_L
GN_No:  rts
GlintCls:
        .byte 0,0,0,0,0,0, 8,8,8,8,8,8,8, 16,16,16,16,16,16,16,16
GlintL: .byte $07,$03,$01,$0F,$03,$07,$00,$00
        .byte $1F,$0C,$3C,$03,$00,$0F,$00,$00
        .byte $7E,$00,$F0,$03,$00,$1C,$00,$00
GlintR: .byte $E0,$C0,$F0,$80,$E0,$C0,$00,$00
        .byte $80,$F8,$00,$F0,$3C,$F0,$00,$00
        .byte $00,$7E,$00,$F8,$0F,$00,$00,$00

MoonCol: .byte 0,0,0,0,0,0,0,0,0,$12,$14,$16,$1A,$1C,$18,$14,0,0,0,0,0,0,0,0,0  ; by P_SKY
Sheen:   .byte 6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
         .byte 6,6,6,6,6,6,6,8,8,10,12,14,14,12,10,8
