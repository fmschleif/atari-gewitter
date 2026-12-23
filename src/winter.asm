; ====================================================================
; winter.asm - snow, the lake freezes over, thaw
; ====================================================================
; Still the scene of dawn.asm: the Fuji is characters, so with the sun gone all
; four players are free, and are snowflakes.  The northern glow is only two more
; steps of the sky, SKY_SNOW+1 and SKY_GLOW.
; ====================================================================
WinterInit:
        lda #0
        sta SkSeg
        ldx #WATER_H-1
WI_L:   lda #0
        sta IceL,x
        lda #WATER_WBYTES
        sta IceR,x
        dex
        bpl WI_L
        ldx #FLAKES-1
WI_F:   lda WI_Y,x
        sta FlkY,x
        dex
        bpl WI_F
        ldx #3
WI_X:   lda WI_HP,x
        sta FlkX,x
        dex
        bpl WI_X
        rts
WI_Y:   .byte 0,30,14,50,45,90,66,101,99,133,120,149,160,181,177,204,210,236,225,247
WI_HP:  .byte 62,100,136,176

; --------------------------------------------------------------------
; Main loop
; --------------------------------------------------------------------
WinterScene:
        lda PCur+P_SKY
        cmp #SKY_WINTER
        lda #0
        rol                     ; 1 from there on
        cmp Winter
        beq WS_Same
        sta Winter
        tax
        beq WS_Same
        ldx #SKY_ROWS*40/2      ; no sun, so there may be stars: where the
WS_St:  lda SkyBuf-1,x          ; dawn took them away
        bne WS_S1
        lda SkyMap-1,x
        sta SkyBuf-1,x
WS_S1:  lda SkyBuf+SKY_ROWS*20-1,x
        bne WS_S2
        lda SkyMap+SKY_ROWS*20-1,x
        sta SkyBuf+SKY_ROWS*20-1,x
WS_S2:  dex
        bne WS_St
        lda #<400               ; the sky is overcast
        sta CloudLo
        lda #>400
        sta CloudHi
WS_Same:
        ldx #0                  ; who are the players?
        lda Winter
        beq WS_Mode
        lda PCur+P_LOGO         ; the sun, while there is some of it
        cmp #HIDDEN
        bne WS_Mode
        inx
WS_Mode:
        cpx PlMode
        beq Freeze
        lda #0
        sta PlMode              ; hands off, vertical blank
        tay
WS_Wip: sta Player0,y
        sta Player1,y
        sta Player2,y
        sta Player3,y
        iny
        bne WS_Wip
        stx PlMode

; The ice: one step a pass towards P_ICE.  Every row is open from IceL to IceR,
; and only that is computed; a byte the ice has reached is made ice once and
; then stays as it is, waves and all.
Freeze:
        lda IceAt
        cmp PCur+P_ICE
        bne IC_Go
        jmp Crack
IC_Go:  bcs IC_Thaw
        inc IceAt
        bne IC_Do               ; always
IC_Thaw:
        dec IceAt
IC_Do:  ldx #WATER_H-1
IC_Row: lda ScrLoTab,x
        sta SrcPtr
        lda ScrHiTab,x
        sta SrcPtr+1
        lda IceAt
        sec
        sbc IceDl,x
        bcs IC_L
        lda #0
IC_L:   sta TmpLo
        lda IceAt
        sec
        sbc IceDr,x
        bcs IC_R
        lda #0
IC_R:   eor #$FF
        sec
        adc #WATER_WBYTES
        sta TmpHi
        cmp TmpLo
        beq IC_Shut
        bcs IC_Both
IC_Shut:
        lda IceL,x              ; the banks have met
        sta TmpLo
        sta TmpHi
IC_Both:
        ldy IceL,x
        lda TmpLo
        sta IceL,x
        sta TmpM
        jsr IceRun
        ldy TmpHi
        lda IceR,x
        sta TmpM
        tya
        sta IceR,x
        jsr IceRun
        dex
        bpl IC_Row
        rts

; Bytes Y .. TmpM-1 of the row become ice: pale, little contrast, some glitter.
IceRun: cpy TmpM
        bcs IC_Ret
        lda (SrcPtr),y
        lsr
        lsr
        and #$33
        clc
        adc #$55
        sta TmpH
        lda RANDOM
        cmp #7
        bcs IC_Dull
        ora #$08
        ora TmpH
        sta TmpH
IC_Dull:
        lda TmpH
        sta (SrcPtr),y
        iny
        bne IceRun              ; always
IC_Ret: rts

; Cracks run out from the middle, dark with a bright edge.
Crack:  jsr SkTrack
        lda PCur+P_CRACK
        bne CK_Go
        sta CrkN
        rts
CK_Go:  lda CrkN
        bne CK_Run
        ldx #CRACKS-1
CK_New: lda #40
        sta CrkX,x
        lda #27
        sta CrkY,x
        dex
        bpl CK_New
        lda #44                 ; and are heard
        sta RumbleCnt
        lda #0
CK_Run: cmp #30
        bcs IC_Ret
        inc CrkN
        ldx #CRACKS-1
CK_L:   lda RANDOM
        and #1
        sta TmpM                ; up, but not always
        lda CrkY,x
        sec
        sbc TmpM
        cmp #2
        bcs CK_Y
        lda #2
CK_Y:   sta CrkY,x
        lda RANDOM
        and #1
        clc
        adc CK_Dx,x
        clc
        adc CrkX,x
        cmp #79
        bcs CK_N                ; ashore
        sta CrkX,x
        lda #1
        jsr CK_Put
        inc CrkX,x
        lda #1
        jsr CK_Put
        dec CrkX,x
        inc CrkY,x
        lda #13
        jsr CK_Put
        dec CrkY,x
CK_N:   dex
        bpl CK_L
        rts
CK_Put: sta TmpM
        ldy CrkY,x
        lda CrkX,x
        jmp PlotWaterPx
CK_Dx:  .byte $FE,$FF,0,1

; --------------------------------------------------------------------
; Vertical blank
; --------------------------------------------------------------------
; The far snow is in the characters, like the far rain: two flakes in each strip
; of 24 scanlines, slower, and swaying by a pixel or two.
SnowStrips:
        sta SnowUp
        ldx #STRIPS-1
SN_L:   lda StripOfs,x
        sta VPtr
        lda #>[SkyFont+STRIP_GLYPH*8]
        sta VPtr+1
        txa
        eor LifeCnt
        and SN_Mask,x
        bne SN_N
        ldy StripAt,x
        jsr SN_Wipe
        jsr SN_Half
        jsr SN_Wipe
        lda PCur+P_SNOW
        cmp SN_Min,x
        bcc SN_N
        ldy StripAt,x
        iny
        cpy #24
        bcc SN_In
        ldy #0
SN_In:  tya
        sta StripAt,x
        jsr SN_Put
        jsr SN_Half
        jsr SN_Put
SN_N:   dex
        bpl SN_L
        rts
SN_Half:
        tya
        clc
        adc #13
        cmp #24
        bcc SN_H
        sbc #24
SN_H:   tay
        rts
SN_Wipe:
        lda #0
        sta (VPtr),y
        rts
SN_Put: sty VTmp
        tya
        lsr
        lsr
        clc
        adc SN_Ph,x
        and #7
        tay
        lda SN_Pix,y
        ldy VTmp
        sta (VPtr),y
        rts
SN_Mask: .byte 1,3,1,3
SN_Min: .byte 1,2,3,2
SN_Ph:  .byte 0,3,5,6
SN_Pix: .byte $80,$20,$08,$02,$02,$08,$20,$80

WinterTick:
        lda PlMode
        bne WT_On
        rts
WT_On:  jsr Skater
        bcc WT_Fl
        rts
; --- near snow: 20 flakes, one colour clock pair wide, two lines high -
WT_Fl:  ldx #3
FK_S:   lda FlkAcc,x
        clc
        adc FK_Spd,x
        sta FlkAcc,x
        lda #0
        rol
        sta FlkMv,x
        lda LifeCnt             ; the wind
        and FK_Wind,x
        bne FK_NoW
        dec FlkX,x
        lda FlkX,x
        cmp #48
        bcs FK_NoW
        lda #192
        sta FlkX,x
FK_NoW: dex
        bpl FK_S
        lda #0
        sta VPtr
        ldx #FLAKES-1
FK_L:   txa
        and #3
        tay
        clc
        adc #>Player0
        sta VPtr+1
        lda FlkMv,y
        beq FK_N
        ldy FlkY,x
        lda #0
        sta (VPtr),y
        iny
        tya
        sta FlkY,x
        cpy #TOPLINE            ; a new one, while it snows
        bne FK_Old
        lda PCur+P_SNOW
        cmp #2
        lda #0
        rol
        sta FlkOn,x
FK_Old: lda FlkOn,x
        beq FK_N
        lda FK_Pix,x
        cpy #HORIZON+WATER_SCAN-1
        bcc FK_In
        lda #0                  ; out of the picture
        sta FlkOn,x
FK_In:  sta (VPtr),y
        iny
        sta (VPtr),y
FK_N:   dex
        bpl FK_L
        rts
FK_Spd: .byte 255,200,225,180
FK_Wind: .byte 3,7,3,7
FK_Pix: .byte $80,$10,$04,$20,$08,$40,$01,$02,$20,$04,$80,$10,$02,$08,$10,$40,$40,$01,$08,$04

