; ====================================================================
; sky.asm - colours and the cloud scroll.  Vertical blank only, except
; InitSky.
; ====================================================================
; NTSC and PAL number their hues about one step apart.  The palettes are
; drawn for PAL; on an NTSC machine every colour that is not grey moves up.
SKYPAL_N     = 25*6+16*6        ; two runs, each less than a page
HUES_N       = 9+64+16+16
FixHues:
        lda #0
        sta HueOfs
        lda PAL
        and #$0E
        beq FH_Ret
        lda #$10
        sta HueOfs
        lda SR_LRd+1
        clc
        adc #$10
        sta SR_LRd+1
        ldx #SKYPAL_N           ; every palette of gen_art.py in one go
FH_S:   lda SkyPal-1,x
        jsr FH_One
        sta SkyPal-1,x
        dex
        bne FH_S
        ldx #HUES_N
FH_S2:  lda SunRow-1,x
        jsr FH_One
        sta SunRow-1,x
        dex
        bne FH_S2
        ldx #59
FH_F:   lda FlashFull,x
        jsr FH_One
        sta FlashFull,x
        dex
        bpl FH_F
        ldx #24
FH_M:   lda MoonCol,x
        jsr FH_One
        sta MoonCol,x
        dex
        bpl FH_M
FH_Ret: rts
FH_One: cmp #$10
        bcc FH_Ret
        cmp #$E0
        bcs FH_Gold
        adc #$10
        rts
FH_Gold:
        adc #$3F                ; PAL's yellowest hue is E, NTSC's is 2: + carry
        rts

InitSky:
        ldx #0
IK_L:   lda SkyMap,x
        sta SkyBuf,x
        lda SkyMap+SKY_ROWS*40-256,x
        sta SkyBuf+SKY_ROWS*40-256,x
        inx
        bne IK_L
        ldx #STRIPS-1
IK_S:   lda IK_Ph,x
        sta StripAt,x
        dex
        bpl IK_S
        rts

IK_Ph:  .byte 0,9,15,20

; The backdrop is five edges between six shades, blue at night.  When P_SKY takes a
; step they all set out at once and arrive together PRate frames later, one
; scanline at a time.  An edge is not a line but a zone of 16 in which the two
; shades alternate, more and more of the one and less of the other; LineCol is
; the result, one colour a scanline, 16 unseen ones at either end.
; The colours of clouds, stars and hills, and the moon, go shade by shade.
MOON_PACE    = 12               ; frames a shade
SKY_EDGES    = 5
SKY_OFS      = 16               ; LineCol's entry for the top of the picture

SkyInit:
        ldx #SKY_LINES-1
        lda #0
YI_L:   sta LineCol,x
        sta LineLev,x
        dex
        cpx #$FF
        bne YI_L
        ldx #ALL_ROWS-1
YI_R:   sta RowLen,x
        dex
        bpl YI_R
        sta LevAt
        ldx #5
YI_C:   lda Shades+48,x         ; the night's
        sta LevCol,x
        lda #0
        sta ColNow,x
        dex
        bpl YI_C
        sta ColAcc
        sta ColAt
        sta MoonNow
        ldx #SKY_EDGES-1
YI_E:   lda SkyEdge+SKY_BLACK*5,x       ; all below the horizon
        sta EdgeAt,x
        dex
        bpl YI_E
        stx SkyWas
        lda #1
        sta MoonCnt
        sta LevCnt
        rts

SkyFade:
        lda PRate+P_SKY
        bne YF_Rate
        lda #1
YF_Rate:
        sta SkyRate
        lda PCur+P_SKY
        cmp SkyWas
        beq YF_Go
        sta SkyWas              ; how far has each edge to go?
        asl
        asl
        adc SkyWas
        adc #SKY_EDGES-1
        tay
        ldx #SKY_EDGES-1
YF_New: lda SkyEdge,y
        sta EdgeTo,x
        sec
        sbc EdgeAt,x
        bcs YF_Abs
        eor #$FF
        adc #1
YF_Abs: cmp SkyRate             ; a line a frame is the limit
        bcc YF_Dst
        lda SkyRate
YF_Dst: sta EdgeDst,x
        lda #0
        sta EdgeAcc,x
        dey
        dex
        bpl YF_New
YF_Go:  ldx #SKY_EDGES-1
YF_L:   lda EdgeAt,x
        cmp EdgeTo,x
        beq YF_N
        lda EdgeAcc,x
        clc
        adc EdgeDst,x
        cmp SkyRate
        bcc YF_Wait
        sbc SkyRate
        sta EdgeAcc,x
        lda EdgeAt,x
        cmp EdgeTo,x
        bcc YF_Down
        dec EdgeAt,x            ; up: brighter
        lda EdgeAt,x
        ldy #1
        jsr MoveEdge
        jmp YF_N
YF_Down:
        inc EdgeAt,x
        ldy #0
        jsr MoveEdge
        jmp YF_N
YF_Wait:
        sta EdgeAcc,x
YF_N:   dex
        bpl YF_L

        lda ColAcc              ; six colours, twice round per step
        clc
        adc #12
        sta ColAcc
        cmp SkyRate
        bcc YF_Moon
        sbc SkyRate
        sta ColAcc
        ldx ColAt
        dex
        bpl YF_In
        ldx #5
YF_In:  stx ColAt
        lda SkyWas              ; times 6
        asl
        adc SkyWas
        asl
        adc ColAt
        tay
        lda SkyPal,y
        sta VTmp
        lda ColNow,x
        jsr StepCol
        sta ColNow,x
YF_Moon:
        dec MoonCnt
        bne SF_Ret
        lda #MOON_PACE
        sta MoonCnt
        ldy PCur+P_SKY
        lda MoonCol,y
        sta VTmp
        lda MoonNow
        jsr StepCol
        sta MoonNow
SF_Ret: rts

; An edge has moved between A and A+1; Y = 1 brighter, 0 darker.  Changes the
; scanlines, on average one, for which that crosses the dither.  Keeps X.
MoveEdge:
        sta EdgeA
        sty EdgeUp
        stx EdgeX
        ldx #7
ME_L:   lda Dither,x
        clc
        adc EdgeA
        tay
        and #7
        sta VTmp
        cpx VTmp
        bne ME_N
        ldx EdgeUp
        beq ME_Dark
        ldx LineLev,y
        inx
        bne ME_Set              ; always
ME_Dark:
        ldx LineLev,y
        dex
ME_Set: txa
        sta LineLev,y
        lda LevCol,x
        sta LineCol,y
        cpy #SKY_OFS
        bcc ME_Back
        cpy #SKY_OFS+SKY_SCAN
        bcs ME_Back
; How many scanlines of this row, from its third on, does the interrupt have
; to set?  Up to the last one that differs from the one before.
        tya
        ora #7
        tay
        lsr
        lsr
        lsr
        sec
        sbc #SKY_OFS/8
        sta EdgeRow
        ldx #6
ME_Scan:
        lda LineLev,y
        cmp LineLev-1,y
        bne ME_Fnd
        dey
        dex
        bne ME_Scan
        lda LineLev,y           ; third to eighth are alike: the second?
        cmp LineLev-1,y
        beq ME_Fnd
        inx
ME_Fnd: txa
        ldx EdgeRow
        sta RowLen,x
ME_Back:
        ldx VTmp                ; where we were
ME_N:   dex
        bpl ME_L
        ldx EdgeX
        rts

; A = a colour -> one step nearer to VTmp: first the hue, one at a time round
; the colour wheel, then the brightness.  Out of black and grey the hue comes
; at once, into them it goes last.
StepCol:
        cmp VTmp
        beq SF_Ret
        sta VTmp2
        eor VTmp
        and #$F0
        beq ST_Lum
        lda VTmp2
        and #$F0
        beq ST_New
        lda VTmp
        and #$F0
        beq ST_Grey
        cmp VTmp2
        lda VTmp2
        bcc ST_HDn
        adc #$0F                ; and the carry
        rts
ST_HDn: sbc #$0F                ; and the borrow
        rts
ST_New: lda VTmp
        and #$F0
        ora VTmp2
        rts
ST_Grey:
        lda VTmp2
        and #$0F
        cmp VTmp
        bne ST_Lum
        rts
ST_Lum: lda VTmp
        and #$0F
        sta VTmp
        lda VTmp2
        and #$0F
        cmp VTmp
        lda VTmp2
        bcc ST_Up
        sbc #2
        rts
ST_Up:  adc #2
        rts

; The six shades themselves: each step of the dawn has its own.  One of them
; one step every third frame, and the scanlines that have it.  Last thing in the
; vertical blank: it may take a while and nobody waits for it.
ShadeStep:
        dec LevCnt
        bne HS_Ret
        lda VCOUNT              ; too late for today?
        cmp #60
        bcc HS_Now
        cmp #120
        bcs HS_Now
        inc LevCnt
        rts
HS_Now:
        lda #3
        sta LevCnt
        ldx LevAt
        dex
        bpl HS_In
        ldx #5
HS_In:  stx LevAt
        lda PCur+P_SKY
        cmp #SKY_BLACK
        bcc HS_Day
        sbc #SKY_WINTER-SKY_BLACK-1     ; winter's follow the night's,
        cmp #SKY_BLACK+1
        bpl HS_Day
        lda #SKY_BLACK                  ; which has only one set
HS_Day: sta VTmp
        asl
        adc VTmp
        asl
        adc LevAt
        tay
        lda Shades,y
        sta VTmp
        lda LevCol,x
        cmp VTmp
        beq HS_Ret
        jsr StepCol
        sta LevCol,x
        ldy #SKY_LINES-1
HS_L:   txa
        cmp LineLev,y
        bne HS_N
        lda LevCol,x
        sta LineCol,y
HS_N:   dey
        cpy #$FF
        bne HS_L
HS_Ret: rts

; What the interrupts will read: the sky as it is, or one of the flash palettes
; while a strike is lit.
SkyColours:
        ldx Flash
        stx DithOff
        beq SC_Calm
        lda FlashPalLo-1,x
        sta VPtr
        lda FlashPalHi-1,x
        sta VPtr+1
        ldy #19
SC_L:   lda (VPtr),y
        sta SkyTab,y
        dey
        bpl SC_L
        bmi SC_Set              ; always
SC_Calm:
        ldy #SKY_OFS+ALL_ROWS*8-8       ; the first line of each row...
        lda Kernel
        beq SC_First
        ldy #SKY_OFS+ALL_ROWS*8-4       ; ...but a middling one for the busy
SC_First:                               ; loop, which has one colour a row
        ldx #ALL_ROWS-1
SC_Row: lda LineCol,y
        sta SkyTab,x
        tya
        sec
        sbc #8
        tay
        dex
        bpl SC_Row
        ldx #5
SC_C:   lda ColNow,x
        sta SkyCols,x
        dex
        bpl SC_C
SC_Set: lda SkyTab+1
        sta TopNext
        lda DawnAt              ; COLPF2 row by row: the hills' rim, or gold
        beq SC_Rim
        lda PCur+P_GOLD
        beq SC_Rim
        jsr GoldRows
        jmp SC_Regs
SC_Rim: lda SkyCols+5
        ldx #SKY_ROWS-1
SC_R:   sta RimRow,x
        dex
        bpl SC_R
SC_Regs:
        lda SkyTab
        sta COLBK
        lda SkyCols
        sta COLPF0
        lda SkyCols+1
        sta COLPF1
        lda SkyCols+2
        sta COLPF2
        lda #$0E                ; the bolts, or a light in a window
        ldx BoltLit
        bne SC_Bolt
        lda WinCol
SC_Bolt:
        sta COLPF3
        ldx GreyOn
        lda GG_Fn,x
        sta CHBASE
        lda GG_Pr,x
        sta PRIOR
        rts

CloudScroll:
        lda PCur+P_CLOUD
        beq CS_Set
        inc CloudCnt
        cmp CloudCnt
        bne CS_Set
        lda #0
        sta CloudCnt
        lda CloudHi             ; 208 characters is as far as a row goes
        cmp #>[208*4]
        bne CS_Go
        lda CloudLo
        cmp #<[208*4]
        beq CS_Set
CS_Go:  inc CloudLo
        bne CS_Set
        inc CloudHi
CS_Set: lda CloudLo
        and #3
        eor #3
        ldx GreyOn
        beq CS_Fin
        and #2                  ; a pixel of GTIA 9 is two clocks
CS_Fin: sta HSCROL
        lda CloudHi
        sta VTmp
        lda CloudLo
        lsr VTmp
        ror
        lsr VTmp
        ror
        sta DList+4
        sta DList+7
        sta DList+10
        sta DList+13
        rts
