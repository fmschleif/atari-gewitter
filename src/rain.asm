; ====================================================================
; rain.asm
; ====================================================================
; Rain: the level, the falling drops, splashes and the ripple.
;
; Falling drops are glyphs in the sky's character rows, not pixels in the
; water, and are drawn only into empty cells: a drop vanishes behind a star or
; a hill and never has to put anything back. Splashes are stamped into the buffer after rendering, and the buffer is
; rewritten every frame, so nothing here ever has to erase anything.
; ====================================================================

; ==================================================
; Rain - once per frame, before rendering
; ==================================================
ClearRain:
        ldx #FALL_MAX-1
CR_F:   lda #0
        sta FallAct,x
        sta FallOn,x
        dex
        bpl CR_F
        ldx #SPL_MAX-1
CR_S:   lda #0
        sta SplAct,x
        dex
        bpl CR_S
        rts

UpdateRain:
        ldx PCur+P_RAIN
        beq UR_NoSpawn
        dec SpawnCnt
        bne UR_NoSpawn
        lda SpawnRate,x
        sta SpawnCnt
        jsr SpawnFall
        lda PCur+P_RAIN         ; a downpour: two at a time
        cmp #RAIN_MAX
        bcc UR_NoSpawn
        jsr SpawnFall
UR_NoSpawn:
        jsr UpdateFalls
        jsr UpdateSplashes
        jmp UpdateRipple
; passes between drops, by rain level
SpawnRate:
        .byte 0,34,12,5,2,1

; ------------------------------
; Falling drops
; ------------------------------
SpawnFall:
        ldx #FALL_MAX-1
SF_L:   lda FallAct,x
        beq SF_Free
        dex
        bpl SF_L
        rts                     ; all in flight, skip this one
SF_Free:
        jsr Rnd
        and #127
        cmp #80
        bcc SF_X
        sbc #64                 ; 16..63 twice as often as the edges
SF_X:
        sta FallX,x
        jsr Rnd
        and #31                 ; land anywhere, 0..31, so depth shows
        sta FallRowT,x
        lda #0
        sta FallPosLo,x
        sta FallOn,x
        lda #SPLIT_SCAN         ; out of the clouds
        sta FallPosHi,x
        lda #<DROP_VEL0
        sta FallVelLo,x
        lda #>DROP_VEL0
        sta FallVelHi,x
        lda #1
        sta FallAct,x
        rts

UpdateFalls:
        ldx #FALL_MAX-1
UF_L:   lda FallAct,x
        beq UF_Next
        jsr FallErase
        clc
        lda FallVelLo,x
        adc #<DROP_GRAV
        sta FallVelLo,x
        lda FallVelHi,x
        adc #>DROP_GRAV
        sta FallVelHi,x
        clc
        lda FallPosLo,x
        adc FallVelLo,x
        sta FallPosLo,x
        lda FallPosHi,x
        adc FallVelHi,x
        sta FallPosHi,x
        ; landed?  Below the horizon one unit is one row of the water
        sec
        sbc #SKY_SCAN
        bcc UF_Draw
        cmp FallRowT,x
        bcc UF_Draw
        jsr FallLand
        lda #0
        sta FallAct,x
        jmp UF_Next
UF_Draw:
        jsr FallDraw
UF_Next:
        dex
        bpl UF_L
        rts

; X = slot -> SrcPtr = text row base, Y = column.  X preserved.
FallPtr:
        lda FallCell,x
        tay
        lda SkyLoTab,y
        sta SrcPtr
        lda SkyHiTab,y
        sta SrcPtr+1
        ldy FallCol,x
        rts

FallErase:
        lda FallOn,x
        beq FE_Ret
        jsr FallPtr             ; put back what the map has there
        clc
        lda SrcPtr
        adc #<[SkyMap-SkyBuf]
        sta DLPtr
        lda SrcPtr+1
        adc #>[SkyMap-SkyBuf]
        sta DLPtr+1
        lda (DLPtr),y
        sta (SrcPtr),y
        lda #0
        sta FallOn,x
FE_Ret: rts

FallDraw:
        lda FallPosHi,x
        cmp #SKY_SCAN
        bcs FD_Ret              ; over the water, drawn after rendering
        sec
        sbc #SPLIT_SCAN
        sta TmpM
        lsr
        lsr
        lsr
        sta FallCell,x
        lda FallX,x
        lsr
        sta FallCol,x
        lda TmpM
        and #7
        bcc FD_Lft              ; carry: which half of the cell
        ora #8
FD_Lft: ora #RAIN_GLYPH
        sta TmpH
        jsr FallPtr
        lda (SrcPtr),y
        cmp #STRIP_GLYPH        ; a star or a hill: pass behind it
        bcc FD_Ret
        cmp #RAIN_GLYPH         ; another drop
        bcs FD_Ret
        lda TmpH
        sta (SrcPtr),y
        lda #1
        sta FallOn,x
FD_Ret: rts

FallLand:
        jsr FallErase
        lda FallX,x
        sta TmpLo
        lda FallRowT,x
        sta TmpHi
        stx TmpX
        jsr SpawnSplash
        jsr StartRing
        ldx TmpX
        rts

; TmpLo = x, TmpHi = row.  Claims the ripple if it is free and the row in range.
StartRing:
        lda RipOn
        bne FL_Ret
        lda TmpHi
        cmp #RIP_ROW_MIN
        bcc FL_Ret
        cmp #RIP_ROW_MAX
        bcs FL_Ret
        sta RipRow
        asl
        asl
        sta RipCy
        lda TmpLo
        jsr CalcOff
        lda OffE
        sta RipOffE
        lda OffO
        sta RipOffO
        lda #0
        sta RipPhLo
        lda #1
        sta RipPhHi
        lda #7
        sta RipAmp
        sta RipOn
        lda RipRow              ; far drops a little higher, but only a little
        lsr
        clc
        adc #DROP_FBASE
        sta Ch2Frq
        lda FishT               ; not while a fish leaps: it has its own sound
        bne FL_Ret
        lda #DROP_VOL0
        sta Ch2Vol
FL_Ret: rts

; What the vertical blank asked for: sparks, drips and the fish.
ServeSplash:
        lda SpReq
        beq FL_Ret
        ldx SpX
        stx TmpLo
        ldx SpRow
        stx TmpHi
        ldx #0
        stx SpReq
        lsr
        php
        jsr SpawnSplash
        plp
        bcc StartRing
        rts

; ------------------------------
; Splashes
; ------------------------------
; TmpLo = x, TmpHi = row
SpawnSplash:
        ldx #SPL_MAX-1
SS_L:   lda SplAct,x
        beq SS_Free
        dex
        bpl SS_L
        rts
SS_Free:
        jsr SoundTick
        lda TmpLo
        sta SplX,x
        lda TmpHi
        sta SplRow,x
        lda #1
        sta SplAct,x            ; stored as age+1
        rts

UpdateSplashes:
        ldx #SPL_MAX-1
US_L:   lda SplAct,x
        beq US_N
        clc
        adc #1
        cmp #SPL_AGES+1
        bcc US_S
        lda #0
US_S:   sta SplAct,x
US_N:   dex
        bpl US_L
        rts

; ------------------------------
; Ripple - the one additive source
; ------------------------------
UpdateRipple:
        lda RipOn
        beq UR2_Ret
        clc
        lda RipPhLo
        adc #<DROP_PH_INC
        sta RipPhLo
        lda RipPhHi
        adc #>DROP_PH_INC
        sta RipPhHi
        cmp #DROP_PH_END
        bcc UR2_Amp
        lda #0
        sta RipOn               ; ring has left the picture
        rts
UR2_Amp:
        lsr
        lsr
        lsr
        lsr
        lsr
        sta TmpM
        lda #7
        sec
        sbc TmpM
        sta RipAmp
UR2_Ret:
        rts

; ------------------------------
; The rain behind the drops
; ------------------------------
; Twenty drops are a shower, not a storm.  Every empty cell of the sky holds
; one of twelve glyphs, three on top of each other making a strip 24 scanlines
; high, and moving one streak inside each strip moves it everywhere at once.
; Vertical blank, about 400 cycles, for the whole sky at full frame rate.
RainStrips:
        lda PCur+P_SNOW
        beq RS_NoSn
        jmp SnowStrips
RS_NoSn:
        lda SnowUp
        beq RS_Rain
        lda #0                  ; the last flakes
        sta SnowUp
        ldx #STRIPS*24
RS_Wip: sta SkyFont+STRIP_GLYPH*8-1,x
        dex
        bne RS_Wip
RS_Rain:
        lda PCur+P_RAIN
        cmp #3
        bcs RS_On
        lda StripsUp            ; one last pass wipes them
        beq RS_Ret
        lda #0
RS_On:  sta StripsUp
        ldx #STRIPS-1
RS_K:   lda StripOfs,x
        sta VPtr
        lda #>[SkyFont+STRIP_GLYPH*8]
        sta VPtr+1
        ldy StripAt,x           ; wipe
        lda #0
        jsr RS_Put
        lda PCur+P_RAIN
        cmp StripMin,x          ; heavier rain wakes more strips
        bcc RS_N
        lda StripAt,x
        clc
        adc StripVel,x
        cmp #24
        bcc RS_In
        sbc #24
RS_In:  sta StripAt,x
        tay
        lda StripPix,x
        jsr RS_Put
RS_N:   dex
        bpl RS_K
RS_Ret: rts
RS_Put: sta VTmp
        lda #STRIP_LEN
        sta VTmp2
RS_P:   lda VTmp
        sta (VPtr),y
        iny
        cpy #24
        bne RS_NW
        ldy #0
RS_NW:  dec VTmp2
        bne RS_P
        rts
StripOfs: .byte <[SkyFont+STRIP_GLYPH*8],<[SkyFont+STRIP_GLYPH*8+24]
          .byte <[SkyFont+STRIP_GLYPH*8+48],<[SkyFont+STRIP_GLYPH*8+72]
StripPix: .byte $80,$08,$20,$02         ; one colour clock of COLPF1
StripVel: .byte 5,4,5,4
StripMin: .byte 3,4,5,5
