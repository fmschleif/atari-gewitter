; ====================================================================
; render.asm
; ====================================================================
; RenderWater: the pixel loop, and 92% of the frame.
;
; Three sine sources summed per pixel, quantised to 16 luminances with a Bayer
; dither. Unrolled, table-driven, and the reason every other subsystem is
; measured in cycles.
;
; The weather reaches it in three places, all outside the pixel loop: which
; page the waves are read from (WavePg, their height), the shade tables
; (BuildShade, their brightness) and SlowTime's step (their speed).
; ====================================================================

; RenderWater
; ==================================================
RenderWater:
        clc
        lda PhaseAccLo
        ldx PCur+P_AMP          ; higher waves run faster
        adc WaveInc,x
        sta PhaseAccLo
        lda PhaseAccHi
        adc #0
        sta PhaseAccHi
        sta SlowTime

        clc
        lda R0XAccLo
        adc #<R0X_STEP
        sta R0XAccLo
        lda R0XAccHi
        adc #>R0X_STEP
        cmp #240                ; keep the centre inside the range Wrap80
        bcc XF0                ; folds continuously - see XFOLD
        sbc #XFOLD
XF0:   sta R0XAccHi

        clc
        lda R1XAccLo
        adc #<R1X_STEP
        sta R1XAccLo
        lda R1XAccHi
        adc #>R1X_STEP
        cmp #240                ; keep the centre inside the range Wrap80
        bcc XF1                ; folds continuously - see XFOLD
        sbc #XFOLD
XF1:   sta R1XAccHi

        clc
        lda R0PAccLo
        adc #<R0P_INC
        sta R0PAccLo
        lda R0PAccHi
        adc #>R0P_INC
        sta R0PAccHi

        clc
        lda R1PAccLo
        adc #<R1P_INC
        sta R1PAccLo
        lda R1PAccHi
        adc #>R1P_INC
        sta R1PAccHi

        clc
        lda R2XAccLo
        adc #<R2X_STEP
        sta R2XAccLo
        lda R2XAccHi
        adc #>R2X_STEP
        cmp #240                ; keep the centre inside the range Wrap80
        bcc XF2                ; folds continuously - see XFOLD
        sbc #XFOLD
XF2:   sta R2XAccHi

        clc
        lda R2PAccLo
        adc #<R2P_INC
        sta R2PAccLo
        lda R2PAccHi
        adc #>R2P_INC
        sta R2PAccHi

        lda R2XAccHi
        jsr Wrap80
        jsr CalcOff
        lda OffE
        sta Off2E
        lda OffO
        sta Off2O

        lda R0XAccHi            ; the wrapped centre is consumed straight
        jsr Wrap80              ; away by CalcOff; nothing else needs it
        jsr CalcOff
        lda OffE
        sta DistE0A+1
        lda OffO
        sta DistO0A+1

        lda R1XAccHi
        jsr Wrap80
        jsr CalcOff
        lda OffE
        sta DistE1A+1
        lda OffO
        sta DistO1A+1

; ---- aim the shared third source: background wave 2, or the drop ----
        lda #0                  ; three background waves: no extra DC
        sta DcBiasA+1
        sta FogSt
        lda #64                 ; wave 2 is centred on row 16
        sta SrcCy
        lda Off2E
        sta DistE2A+1
        lda Off2O
        sta DistO2A+1
        ldx PCur+P_AMP
        lda WavePg,x
        sta SinPh0A+2
        sta SinPh0B+2
        sta SinPh1A+2
        sta SinPh1B+2
        sta SinPh2A+2
        sta SinPh2B+2
        sta Src2Wave            ; non-zero: needs a per-row phase
        lda RipOn
        beq RW_Src
        lda #DROP_BIAS          ; the drop replaces one background wave
        sta DcBiasA+1
        lda RipCy
        sta SrcCy
        lda RipOffE
        sta DistE2A+1
        lda RipOffO
        sta DistO2A+1
        lda #0                  ; base = table + 256 - phase, phase 1..255
        sec
        sbc RipPhHi
        sta SinPh2A+1
        sta SinPh2B+1
        ldx RipAmp
        lda AmpHiTab,x
        sta SinPh2A+2
        sta SinPh2B+2
        lda #0
        sta Src2Wave            ; drop phase is fixed for the whole frame
RW_Src:
        ldx FlashCnt            ; lightning: a decaying bias, not on/off
        beq RW_Dark
        lda FlashSeq,x
        clc
        adc DcBiasA+1
        sta DcBiasA+1
RW_Dark:
        .if INTERLACE
        lda Parity              ; alternate row set each frame
        eor #1
        sta Parity
        .else
        lda #0
        .endif
        sta RowY

; --------------------------------------------------
RowLoop:
        lda BirdGo
        beq RL_NoB
        jsr Birds
RL_NoB:
        ldy RowY
        lda IceR,y              ; between the banks of ice, if there is
        sta PL_End+1            ; anything between them
        lda IceL,y
        cmp IceR,y
        bcc RL_Open
        jmp RL_Next
RL_Open:
        lda VyDistTab,y
        sta VyVal
        lda VyPhaseTab,y
        sta VyPhase

        clc
        lda SlowTime
        adc R0PAccHi
        adc VyPhase             ; straight into the two operands; unlike
        sta SinPh0A+1           ; PhaseBase1 this one is not needed again
        sta SinPh0B+1

        clc
        lda SlowTime
        adc R1PAccHi
        adc VyPhase
        sta PhaseBase1
        sta SinPh1A+1
        sta SinPh1B+1

        lda Src2Wave            ; the drop's phase is set once per frame
        beq RL_NoP2
        clc
        lda SlowTime
        adc R2PAccHi
        adc VyPhase
        sta SinPh2A+1
        sta SinPh2B+1
RL_NoP2:

        clc
        lda PhaseBase1
        adc SlowTime
        tax
        ldy RowY                ; mist: no row is darker than P_MIST at the
        tya                     ; horizon, and two less for each row nearer
        asl
        sta TmpM
        lda PCur+P_MIST
        sbc TmpM
        bcc RL_Clear
        cmp BaseTab,y
        bcs RL_Mist
RL_Clear:
        lda BaseTab,y
RL_Mist:
        ror TmpM                ; for FogBank: carry is set if it is mist
        clc
        adc VShiftTab,x         ; 25..195
        sec
        sbc #BASE_SHIFT         ; room for three sources worth of DC
        bcs RL_NoClamp
        lda #0                  ; would underflow on the darkest far rows
RL_NoClamp:
        clc
DcBiasA:
        adc #0                  ; 0 with three waves, DROP_BIAS with a drop
        sta RowB_E+1
        sta RowB_O+1

; Waves 0 and 1 never move vertically, so which DistX row a screen row
; needs is a constant - worked out once at startup instead of twelve
; instructions per row per wave.
        ldy RowY
        lda Dy0Page,y
        sta DistE0A+2
        sta DistO0A+2
        lda Dy1Page,y
        sta DistE1A+2
        sta DistO1A+2

        lda VyVal               ; shared third source
        sec
        sbc SrcCy
        bcs RL_D2P
        eor #$FF
        adc #1
RL_D2P:
        lsr
        lsr
        clc
        adc #>DistX
        sta DistE2A+2
        sta DistO2A+2
        jsr FogBank

        ldx RowY
        lda ScrLoTab,x
        sta ScrRowA+1
        lda ScrHiTab,x
        sta ScrRowA+2

        lda RowY                ; pick the dither row of the 2x2 matrix
        and #1
        tax
        lda ShHiPage,x
        sta PShHi+2
        lda ShLoPage,x
        sta PShLo+2
        lda SatVal,x
        sta PL_SatE+1
        lda SatVal+2,x
        sta PL_SatO+1

        clc
        ldy RowY
        ldx IceL,y

; --------------------------------------------------
; Pixel loop.  X is the byte index; the third source's operands were aimed
; at either background wave 2 or the drop ripple before the row loop began.
; Carry stays clear all the way round: the sums only overflow at the last
; ADC, and both saturation exits clear it again.
; --------------------------------------------------
PixLoop:
DistE0A:
        ldy $FFFF,x
SinPh0A:
        lda SinScaled512,y
DistE1A:
        ldy $FFFF,x
SinPh1A:
        adc SinScaled512,y
DistE2A:
        ldy $FFFF,x
SinPh2A:
        adc SinScaled512,y
RowB_E: adc #0                  ; the row's base, patched
        bcs PL_SatE
        tay
PShHi:
        lda ShadeHi,y
PL_JoinE:
        sta PackHiNib
DistO0A:
        ldy $FFFF,x
SinPh0B:
        lda SinScaled512,y
DistO1A:
        ldy $FFFF,x
SinPh1B:
        adc SinScaled512,y
DistO2A:
        ldy $FFFF,x
SinPh2B:
        adc SinScaled512,y
RowB_O: adc #0
        bcs PL_SatO
        tay
PShLo:
        lda ShadeLo,y
PL_JoinO:
        ora PackHiNib
ScrRowA:
        sta $FFFF,x
        inx
PL_End: cpx #WATER_WBYTES       ; patched; leaves C=0 whenever the branch is taken
        bne PixLoop

RL_Next:
        inc RowY
        .if INTERLACE
        inc RowY
        .endif
        lda RowY
        cmp #WATER_H
        bcs RW_Done
        jmp RowLoop
RW_Done:
        rts

PL_SatE:
        lda #$F0                ; patched by the row
        clc
        bcc PL_JoinE
PL_SatO:
        lda #$0F                ; and this
        clc
        bcc PL_JoinO


WaveInc: .byte 110,120,140,160,185,205,225,240,255
WavePg:
    I .= 0
    .REPT 8
        .BYTE (WaveTabs+I*512)/HI
        I .= I+1
    .ENDR
        .byte >SinScaled512
ShHiPage:  .byte >ShadeHi, >ShadeHi1
ShLoPage:  .byte >ShadeLo, >ShadeLo1
