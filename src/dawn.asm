; ====================================================================
; dawn.asm - the sun, and the Fuji out of the lake
; ====================================================================
; The roles are swapped: the Fuji is characters now, black like the hills, in
; 56 glyphs of its own, seven rows of eight.  That leaves all four players for
; the sun, and since the playfield is in front of the players, hills and Fuji
; cut into it pixel by pixel.  The glyphs lie column by column, so each column is
; one run of 56 bytes and moving the Fuji is copying at an offset.
; ====================================================================
; Main loop: change over when P_DAWN does.  It is dark then.
DawnScene:
        jsr FogWave
        lda PCur+P_DAWN
        cmp DawnAt
        bne DS_Chg
        rts
DS_Chg: tax
        bne DN_In
        jmp DN_Out
DN_In:
        ldx #SKY_ROWS*40/2      ; no stars any more: 1-3 are their glyphs
DN_St1: lda SkyBuf-1,x
        jsr DN_Star
        sta SkyBuf-1,x
        lda SkyBuf+SKY_ROWS*20-1,x
        jsr DN_Star
        sta SkyBuf+SKY_ROWS*20-1,x
        dex
        bne DN_St1
        ldx #0                  ; the hills as they are, in our own glyphs
DN_Bg:  lda RiseBg,x
        sta SkyFont+RISE_GLYPH*8,x
        lda RiseBg+192,x
        sta SkyFont+RISE_GLYPH*8+192,x
        inx
        bne DN_Bg
        ldx #6                  ; and those on the screen
DN_Row: lda SkyLoTab+RISE_ROW,x
        clc
        adc #RISE_COL
        sta SrcPtr
        lda SkyHiTab+RISE_ROW,x
        adc #0
        sta SrcPtr+1
        ldy #0
        txa
        clc
        adc #RISE_GLYPH
DN_Cell:
        sta (SrcPtr),y
        clc
        adc #7
        iny
        cpy #8
        bne DN_Cell
        dex
        bpl DN_Row
        ldx #23                 ; the clouds' stars: the last three glyphs
        lda #0
DN_CS:  sta CloudFont+1000,x
        dex
        bpl DN_CS
        lda #RISE_H
        sta RiseTop
        lda #0
        sta RiseCol
        sta Wet
        sta GoldY
        sta ShineQ
        sta ShineI
        sta CloudHi             ; the first, small clouds once more
        lda #50
        sta CloudLo
        ldx #5
        lda #$FF
DN_Dr:  sta DripC,x
        dex
        bpl DN_Dr
        lda #<Sun0
        ldy #>Sun0
        ldx #<LOGO_H
        jsr DN_Aim
        lda #1
        sta DawnAt
DS_Same:
        rts
DN_Out: stx DawnAt
        jsr InitSky             ; the stars come back
        ldx #23
DN_CR:  lda SkyFont+8,x         ; the same three
        sta CloudFont+1000,x
        dex
        bpl DN_CR
        ldx #SPLIT_LINE         ; and the sun leaves the moon's place
        lda #0
DN_Sun: sta Player0,x
        sta Player1,x
        sta Player2,x
        sta Player3,x
        dex
        bne DN_Sun
        lda #<Logo0
        ldy #>Logo0
        ldx #<LOGO_H
; A/Y = the first of four pictures one after another, X = their height
DN_Aim: stx TmpM
        sta DL_S0+1
        sty DL_S0+2
        clc
        adc TmpM
        bcc DN_A1
        iny
        clc
DN_A1:  sta DL_S1+1
        sty DL_S1+2
        adc TmpM
        bcc DN_A2
        iny
        clc
DN_A2:  sta DL_S2+1
        sty DL_S2+2
        adc TmpM
        bcc DN_A3
        iny
DN_A3:  sta DL_S3+1
        sty DL_S3+2
        rts
DN_Star:
        cmp #4
        bcs DN_NoSt
        lda #0
DN_NoSt:
        rts

; Vertical blank: move the Fuji, two columns a frame, and the water on it.
DawnTick:
        lda DawnAt
        beq DS_Same
        ldx LevCnt              ; ShadeStep's turn, or the picture is well on
        dex                     ; its way already: NTSC has no time for more
        beq DT_Not
        lda VCOUNT
        cmp #28
        bcc DT_Free
        cmp #120
        bcs DT_Free
DT_Not: rts
DT_Free:
        inc HueAt               ; the water's hue, two of 28 a frame, whenever
        lda HueAt               ; there is time
        and #15
        cmp #14
        bcs DT_Fog              ; the last two of 16 frames are the mist's
        asl
        tay
DT_Hu:  lda PCur+P_WARM
        clc
        adc Lead,y
        sbc #25-1               ; the largest lead: at 0 all of it is blue
        bcs DT_Warm             ; (carry was clear, one more)
        lda #0
DT_Warm:
        tax
        lda HueSeq,x
        sta HueLine,y
        lda PCur+P_MIST         ; mist has no colour
        beq DT_NoMi
        lsr                     ; one clean edge, m/8 - m/32 - 7, and the banks
        lsr                     ; reach across it
        lsr
        sta VTmp
        lsr
        lsr
        eor #$FF
        sec
        adc VTmp
        sec
        sbc #7
        bcc DT_NoMi
        sty VTmp
        cmp VTmp
        bcc DT_NoMi
        lda #0
        sta HueLine,y
DT_NoMi:
        iny
        tya
        lsr
        bcs DT_Hu
        bcc DT_NoFo             ; always
DT_Fog: lda PCur+P_MIST         ; it wanes slowly enough to end by itself
        beq DT_NoFo
        jsr FogTick
DT_NoFo:
        lda RiseCol
        bne DT_Move
        lda #RISE_H
        sec
        sbc PCur+P_RISE
        cmp RiseTop
        beq DT_Drip
        sta RiseTop
        lda #200                ; still dripping four seconds later
        sta Wet
        lda #8
        sta RiseCol
DT_Move:
        dec RiseCol
        jsr DrawCol
        dec RiseCol
        jsr DrawCol
        jmp DT_One
DT_Drip:
        jsr Gild
        lda Wet
        beq DT_One
        dec Wet
; --- drops running down: two of six a frame, two scanlines each time ---
DT_One: ldx DripAt
        dex
        bpl DT_In
        ldx #5
DT_In:  stx DripAt
        jsr Drip
        ldx DripAt
        dex
        stx DripAt
        bpl DT_Two
        ldx #5
        stx DripAt
DT_Two:
Drip:   lda DripC,x
        bmi DP_New
        jsr ColPtrs
        ldy DripY,x             ; put back what is under it
        jsr ColByte
        iny
        jsr ColByte
        iny
        tya
        sta DripY,x
        cpy #RISE_H-1
        bcs DP_Land
        jsr DP_Put
        iny
DP_Put: lda DripP,x             ; only where there is Fuji: a drop is
        and (PMk),y             ; colour 2, a star's
        bne DP_Ret
        cpy RiseTop
        bcc DP_Ret
        lda DripP,x
        eor #$FF
        and (PDst),y
        sta VTmp
        lda DripP,x
        and #$AA
        ora VTmp
        sta (PDst),y
DP_Ret: rts
DP_Land:
        lda DripC,x
        asl
        adc #[SUN_X-48]/2
        sta SpX
        lda #1
        sta SpRow
        sta SpReq
        lda #$FF
        sta DripC,x
        rts
DP_New: lda Wet
        beq DP_Ret
        lda RANDOM
        and #3
        bne DP_Ret
        lda RANDOM
        and #7
        sta DripC,x
        lda RANDOM
        and #15
        clc
        adc RiseTop
        and #$FE
        cmp #RISE_H-4
        bcs DP_No
        sta DripY,x
        lda RANDOM
        and #3
        tay
        lda DP_Pix,y
        sta DripP,x
        rts
DP_No:  lda #$FF
        sta DripC,x
        rts
DP_Pix: .byte $C0,$30,$0C,$03

; Column RiseCol of the Fuji, from RiseTop down, and what it uncovers when it
; sinks: three lines, in case one step was too late for a frame of its own.
DrawCol:
        lda RiseCol
        jsr ColPtrs
        ldx #3
        ldy RiseTop
DC_Up:  dey
        bmi DC_Dn
        lda (PBg),y
        sta (PDst),y
        dex
        bne DC_Up
DC_Dn:  ldy RiseTop
        cpy #RISE_H
        bcc *+5
        jmp DP_Ret
DC_L:   lda (PBg),y
        and (PMk),y
        ora (PGl),y
        sta (PDst),y
        iny
        cpy #RISE_H
        bne DC_L
        rts

; One byte of it, wherever.  Keeps X and Y.
ColByte:
        stx CB_KX
        lda (PBg),y
        cpy RiseTop
        bcc CB_St
        and (PMk),y
        ora (PGl),y
        cpy GoldY
        bcs CB_St
        ldx GoldY               ; all gold: that was it already
        cpx #RISE_H
        beq CB_X
        lda (PBg),y
        and (PMk),y
        ora (PGo),y
CB_X:   ldx CB_KX
CB_St:  sta (PDst),y
        rts
CB_KX:  .byte 0

; The light comes down the Fuji: a scanline whenever P_GOLD goes up.  When all
; of it is gold, a gleam crosses it now and then: a slanted band two clocks wide
; in which colour 3 becomes 2.  It covers five columns, one redrawn each frame.
SHINE_END    = 66
Gild:   ldy GoldY
        cpy PCur+P_GOLD
        beq GI_Full
        inc GoldY
        ldx #7
GI_L:   stx VSav2
        txa
        ldy GoldY
        dey
        jsr ColPtrs
        ldy GoldY
        dey
        jsr ColByte
        ldx VSav2
        dex
        bpl GI_L
        rts
GI_Full:
        cpy #RISE_H
        bne GI_Ret
        lda RiseTop             ; no gleam once it sinks
        bne GI_Ret
        lda PCur+P_LOGO         ; nor while the sun moves: that is work enough
        cmp PTgt+P_LOGO
        bne GI_Ret
        lda ShineP
        beq GI_Go
        dec ShineP
GI_Ret: rts
GI_Go:  lda ShineQ
        lsr
        lsr
        sec
        sbc ShineI              ; column + 4
        sbc #4
        cmp #8
        bcs GI_Next
        jsr ShineCol
GI_Next:
        inc ShineI
        lda ShineI
        cmp #5
        bcc GI_Ret
        lda #0
        sta ShineI
        inc ShineQ
        inc ShineQ
        lda ShineQ
        cmp #SHINE_END
        bcc GI_Ret
        lda RANDOM              ; one to three seconds
        and #$7F
        adc #40
        sta ShineP
        lda #0
        sta ShineQ
        rts
VSav2:  .byte 0

; A = column.  The band's left edge is ShineQ - 16 at the top and one clock
; further left every four scanlines.
ShineCol:
        sta VSav2
        jsr ColPtrs
        lda VSav2
        asl
        asl
        sta VTmp
        lda ShineQ
        sec
        sbc #15                 ; + 1: the table begins at -1
        sbc VTmp
        sta VSav2
        ldy #0
SH_Blk: ldx VSav2
        lda #0
        cpx #5
        bcs SH_Msk
        lda SH_Pix,x
SH_Msk: sta SH_M+1
        ldx #4
SH_L:   lda (PGo),y
        sta VTmp
        lsr
        and VTmp
SH_M:   and #0                  ; patched: the low bit of pixels to light up
        eor VTmp
        sta VTmp
        lda (PBg),y
        and (PMk),y
        ora VTmp
        sta (PDst),y
        iny
        dex
        bne SH_L
        dec VSav2
        cpy #RISE_H
        bne SH_Blk
        rts
SH_Pix: .byte $40,$50,$14,$05,$01

; COLPF2 for each row: gold with a sheen that wanders down, P_LCOL its limit.
GoldRows:
        lda PCur+P_LCOL
        asl
        sta VTmp2
        cmp SkyCols+4           ; the bright edges go out with the rest
        bcs GR_Edge
        sta SkyCols+4
GR_Edge:
        lda LifeCnt
        lsr
        lsr
        lsr
        eor #$FF
        sta VTmp
        ldx #SKY_ROWS-1
GR_L:   lda VTmp2
        beq GR_St
        txa
        clc
        adc VTmp
        and #15
        cpx PCur+P_FROST        ; from the top down it turns to ice, behind
        bcs GR_Gold             ; a line of white
        ora #16
GR_Gold:
        tay
        inx
        txa
        dex
        cmp PCur+P_FROST
        bne GR_Seq
        lda #$0E
        cmp VTmp2
        bcc GR_St
GR_Seq: lda GoldSeq,y
        and #$0F
        cmp VTmp2
        bcc GR_Full
        lda GoldSeq,y
        and #$F0
        ora VTmp2
        bne GR_St               ; always
GR_Full:
        lda GoldSeq,y
GR_St:  sta RimRow,x
        dex
        bpl GR_L
        rts

; A = column 0..7 -> the four pointers; the picture's are RiseTop too low, so
; that all four take the same Y.  Keeps X.
ColPtrs:
        tay
        lda C56Lo,y
        clc
        adc #<RiseBg
        sta PBg
        lda C56Hi,y
        adc #>RiseBg
        sta PBg+1
        lda C56Lo,y
        clc
        adc #<[SkyFont+RISE_GLYPH*8]
        sta PDst
        lda C56Hi,y
        adc #>[SkyFont+RISE_GLYPH*8]
        sta PDst+1
        lda C56Lo,y
        sec
        sbc RiseTop
        sta VTmp
        lda C56Hi,y
        sbc #0
        sta VTmp2
        lda VTmp
        clc
        adc #<RiseMk
        sta PMk
        lda VTmp2
        adc #>RiseMk
        sta PMk+1
        lda GoldY               ; once it is all gold it moves as gold
        cmp #RISE_H
        beq CP_Gold
        lda VTmp
        clc
        adc #<RiseGl
        sta PGl
        lda VTmp2
        adc #>RiseGl
        bcc CP_Set              ; always
CP_Gold:
        lda VTmp
        clc
        adc #<RiseGo
        sta PGl
        lda VTmp2
        adc #>RiseGo
CP_Set: sta PGl+1
        lda C56Lo,y
        clc
        adc #<RiseGo
        sta PGo
        lda C56Hi,y
        adc #>RiseGo
        sta PGo+1
        rts
C56Lo:  .byte 0,56,112,168,224,<280,<336,<392
C56Hi:  .byte 0,0,0,0,0,>280,>336,>392

; From SpriteRegs.  The sun is redder the lower it is: a colour per row.
SunRegs:
        lda PlMode
        beq SU_Sun
        jmp WinterRegs
SU_Sun:
        ldx #3
        lda #SUN_X+24
SU_X:   sta LowHP,x
        sec
        sbc #8
        dex
        bpl SU_X
        lda PCur+P_LCOL
        asl
        sta VTmp2
        ldx #SKY_ROWS-1
SU_C:   lda VTmp2               ; P_LCOL limits it, 0 is black
        beq SU_St
        lda SunRow,x
        and #$0F
        cmp VTmp2
        bcc SU_Lum
        lda VTmp2
SU_Lum: sta VTmp
        lda SunRow,x
        and #$F0
        ora VTmp
SU_St:  sta LogoTab,x
        dex
        bpl SU_C
        ldx #3                  ; and among the clouds, once it is up there
SU_Top: lda LowHP,x
        sta HPOSP0,x
        lda LogoTab
        sta COLPM0,x
        dex
        bpl SU_Top

DawnWater:
        lda #0
        sta KernCol
        lda LogoTab+2           ; it glitters where the sun is
        sta GlintCol
        lda #SUN_X
        sta GlintX
        lda #SUN_X+16
        sta GlintX+1
        lda HueLine
        sta WatHue
        ldx PCur+P_LCOL         ; the reflection, while there is light
        beq DW_Dark
        lda #$50                ; of a shadow, or of gold
        ldx GoldY
        cpx #RISE_H/2
        bcc DW_Shad
        ldx PCur+P_FROST
        cpx #5
        lda GoldSeq
        bcc DW_Gold
        lda #$70                ; ice: PAL's 9 would look green here
        bne DW_Shad
DW_Gold:
        and #$F0
        bne DW_Hue              ; always
DW_Shad:
        clc
        adc HueOfs
DW_Hue:
DW_Dark:
        sta GlassCol
        lda #<DLI_Dawn
        sta WatVec
        lda #>DLI_Dawn
        sta WatVec+1
        lda #$4F
        sta DL_WATER+GLASS_LINE*3
        lda #$CF
        sta DL_WATER+MIRROR_LINE*3
        lda PCur+P_RISE         ; from the feet, or as far down as it is
        lsr                     ; out of the water
        eor #$FF
        sec
        adc #MIRROR_N
        sta MirFrom
        clc
        adc #28
        sta DawnEnd
        lda #<HueLine           ; so that the first pair takes the first hue
        sec
        sbc MirFrom
        sta DA_Hu1+1
        sta DA_Hu2+1
        lda #>HueLine
        sbc #0
        sta DA_Hu1+2
        sta DA_Hu2+2
        rts

; The whole lake at dawn: a hue for every two scanlines, and as long as X is in
; MirrorSide the Fuji's reflection, like DLI_Glass.
DLI_Dawn:
        pha
        txa
        pha
        tya
        pha
DA_Sz:  lda #1                  ; the glitter is as wide as the sun; patched
        sta SIZEP0
        sta SIZEP1
        lda #$15
        sta SIZEM
        ldy WobPh
        ldx MirFrom
        cpx #MIRROR_N
        bcs DA_Rest
DA_L:   lda WobTab,y
        clc
        adc #SUN_X+12
        sta GC
        clc
        adc MirrorSide,x
        sta GR
        lda GC
        sec
        sbc MirrorSide,x
        sta GL
        sta WSYNC
DA_Hu1: lda HueLine,x           ; patched
        sta COLBK
        lda GC
        sta HPOSM0
        lda GR
        sta HPOSM1
        lda GL
        sta HPOSM2
        iny
        sta WSYNC
        inx
        cpx #MIRROR_N
        bne DA_L
        sta WSYNC
        lda #0
        sta HPOSM0
        sta HPOSM1
        sta HPOSM2
DA_Rest:
        cpx DawnEnd
        bcs DA_X
DA_L2:  sta WSYNC
DA_Hu2: lda HueLine,x           ; patched
        sta COLBK
        sta WSYNC
        inx
        cpx DawnEnd
        bne DA_L2
DA_X:   pla
        tay
        pla
        tax
        pla
        rti
