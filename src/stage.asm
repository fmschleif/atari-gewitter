; ====================================================================
; stage.asm - storm clouds in GTIA 9, and the morning's mist
; ====================================================================
; In the storm the four rows of clouds are ANTIC 2 with GTIA 9: the same rows and
; the same scrolling, but 16 greys.  Background 0 is the sky, and GTIA ORs its
; colour into the clouds, so lightning lights them up.
;
; Their character set and map take 2K, and there is none left.  But the skater,
; the rising Fuji and the constellation are not on in the storm.  So both sets
; wait under the OS, and P_GREY has one or the other brought to STAGEB, 32 bytes a
; frame.  0: the day's.  1: the storm's, not shown yet, or no longer from the next flash on.
; 2: shown from the next flash on, which hides the change.
; Three pieces, loaded where the players will be; see memmap.inc and pack.py.
; ====================================================================
; --- moved to STAGECODE with the gold ---
; A bank of its own, or atasm complains: until then a table's source is there.
        .BANK
        *= STAGECODE
; Vertical blank, first of all: no interrupt may come while the OS is out.
StageTick:
        ldx #0
        lda PCur+P_GREY
        beq GS_Want
        inx
GS_Want:
        cpx StIs
        beq GS_Go
        stx StIs
        lda #64
        sta StN
GS_Go:  lda StN
        beq GS_Ret
        dec StN
        lda StN
        lsr
        lsr
        lsr
        ora #>STAGEB
        sta GS_To+2
        and #7
        ora GS_Src,x
        sta GS_Fr+2
        lda StN
        asl
        asl
        asl
        asl
        asl
        sta GS_Fr+1
        sta GS_To+1
        php
        sei
        lda PORTB
        pha
        and #$FE
        sta PORTB
        ldy #31
GS_Fr:  lda $FFFF,y             ; patched
GS_To:  sta $FFFF,y             ; patched
        dey
        bpl GS_Fr
        pla
        sta PORTB
        plp
GS_Ret: rts
GS_Src: .byte >UNDERDAY,>UNDERSTORM

; Vertical blank, once Flash is known: which clouds does this frame show?
GreyTick:
        ldy #0
        ldx PCur+P_GREY
        beq GG_Set
        ldy GreyOn
        lda Flash
        beq GG_Set
        ldy #0
        dex
        beq GG_Set
        lda MoonNow             ; players are in front of GTIA 9: no moon
        ora StN
        bne GG_Set
        iny
GG_Set: cpy GreyOn
        beq GG_Ret
        sty GreyOn
        ldx #9
GG_L:   lda GG_Op,y
        sta DList+3,x
        dex
        dex
        dex
        bpl GG_L
        ldx GG_Pg,y
        stx DList+5
        inx
        stx DList+8
        inx
        stx DList+11
        inx
        stx DList+14
GG_Ret: rts
GG_Op:  .byte $D4,$D2
GG_Pg:  .byte >CloudMap,>[STAGEB+$400]
GG_Fn:  .byte >CloudFont,>STAGEB        ; for SkyColours
GG_Pr:  .byte $14,$54
        .if * > DISTXB
        .error "stage.asm runs into DistX"
        .endif

; --- moved to FOGCODE by StageInit ---
        *= FOGCODE
; Vertical blank at dawn.  The feet of the hills vanish in the mist: COLPF0 for each of
; the last 16 scanlines above the lake, four of them in two of 16 frames.
FogTick:
        ldy #$FF
        lda PCur+P_DIM          ; not brighter than the mist on the water
        lsr
        lsr
        sta VTmp
        lda PCur+P_MIST
        lsr
        lsr
        lsr
        lsr
        beq FT_Off
        ldy #FOG_ROW
        sec
        sbc VTmp
        bcs FT_Off
        lda #0
FT_Off: sta VTmp
        sty FogRow
        lda HueAt               ; bits 4 and 0
        and #$11
        cmp #$10
        and #1
        bcc FT_Ev
        ora #2
FT_Ev:  tax
FT_L:   lda VTmp
        clc
        adc FogRamp,x
        sec
        sbc #13
        bcs FT_In
        lda #0
FT_In:  and #$0E
        bne FT_St
        lda ColNow+3            ; the hills'
FT_St:  sta FogLn,x
        inx
        inx
        inx
        inx
        cpx #16
        bcc FT_L
        rts
FogRamp: .byte 0,0,0,1,2,2,3,4,5,5,6,7,7,8,9,10
; A fish falls into the lake by day.  The tune has every voice, but its bass is channels 3
; and 4 joined, and then 3 has an output of its own that nobody hears: its timer runs over
; at 7 kHz, whatever the note.  Good enough to clock noise with, and no voice has to pause.
FishDive:
        lda DawnAt
        beq FI_Set
        ldx FishT
        cpx #FISH_DIVE
        lda #0
        bcc FI_Set
        lda DiveC-FISH_DIVE,x
FI_Set: sta AUDC3
        rts
DiveC:  .byte $02,$04,$04,$03,$03,$02,$02,$01,$01,$01,$01,$00
FogCodeEnd:
        *= FOGVARS
FogLn:  .ds 16
FogRow = DF_Mist+1              ; from this row on the interrupts set them
StIs:   .ds 1                   ; which set is, or is being brought, at STAGEB
StN:    .ds 1                   ; pieces to go
GreyOn: .ds 1                   ; the clouds are GTIA 9
FogSt:  .ds 1                   ; the row before was mist
FogLf:  .ds 1                   ; it stands above the lake as well, see lift.asm:
LfAt:   .ds 1                   ; the next cell
FogUp:  .ds 1                   ; FogWave has the soft sine in place
FogSv:  .ds 4                   ; operands of the third wave
StageEnd:
        .if FogCodeEnd > FOGVARS
        .error "FogTick runs into its variables"
        .endif
        .if StageEnd > SkatePix
        .error "stage.asm runs into the skater"
        .endif

; --- runs where it is loaded, before PMInit clears it ---
        .BANK
        *= STAGEINIT
StageInit:                      ; everything else is in its place
        ldx #FOGVARS-FOGCODE-1
GI_Mv:  lda FOGLOAD,x
        sta FOGCODE,x
        dex
        bpl GI_Mv
        ldx #StageEnd-FOGVARS-1
        lda #0
GI_Cl:  sta FOGVARS,x
        dex
        bpl GI_Cl
        stx FogRow
        lda #>STAGEB
        ldx #>UNDERDAY
; A = page, X = page: 2K from there to there, under the OS
ToUnder:
        sta GU_Fr+2
        stx GU_To+2
        php
        sei
        lda #0
        sta NMIEN
        lda PORTB
        pha
        and #$FE
        sta PORTB
        ldx #8
        ldy #0
GU_Fr:  lda $FF00,y             ; patched
GU_To:  sta $FF00,y             ; patched
        iny
        bne GU_Fr
        inc GU_Fr+2
        inc GU_To+2
        dex
        bne GU_Fr
        pla
        sta PORTB
        lda #$40
        sta NMIEN
        plp
        rts
        .if * > PMBASEA+$780
        .error "StageInit runs into what is loaded behind it"
        .endif

; ====================================================================
; Banks of mist.  In a row of water that mist covers, the third of its three waves is
; not a ring but a long soft bank: BuildBanks draws its phase for each pixel, and the
; time moves it sideways.  The pixel loop does what it always does.
; Both the phases and this code lie in what DistX leaves of its pages: 160 bytes of
; each are distances, 80 more are phases in the first BANK_ROWS, and in the last seven
; not even the low part of the code is loaded there, so these can be loaded in place.
; ====================================================================
BANK_ROWS    = 24
BANK_E       = $A0              ; 40 even pixels of a row, then 40 odd ones
BANK_O       = BANK_E+40
        .BANK
        *= DISTXB+25*256+$A0
; Every row, after its operands are set.  TmpM bit 7: mist covers it.
FogBank:
        bit TmpM
        bpl FB_Off
        lda FogSt
        bne FB_In
        inc FogSt               ; the first: keep what the others will need
        lda DistE2A+1
        sta FogSv
        lda DistO2A+1
        sta FogSv+1
        lda SinPh2A+2
        sta FogSv+2
        lda SinPh2A+1
        sta FogSv+3
        lda #BANK_E
        sta DistE2A+1
        lda #BANK_O
        sta DistO2A+1
        lda #>WaveTabs          ; see FogWave
        sta SinPh2A+2
        sta SinPh2B+2
FB_In:  lda RowY
        clc
        adc #>DistX
        sta DistE2A+2
        sta DistO2A+2
        jmp FB_Ph
FB_Off: lda FogSt
        beq FB_Ret
        jmp FB_Back
FB_Ret: rts
        .if * > DISTXB+26*256
        .error "FogBank is too long"
        .endif

        .BANK
        *= DISTXB+26*256+$A0
FB_Ph:  lda SlowTime
        sta SinPh2A+1
        sta SinPh2B+1
        ldx #BANK_DC
        lda Src2Wave
        bne FP_NoDr
        ldx #BANK_DC+DROP_BIAS  ; there is a drop, but not in this row
FP_NoDr:
        stx TmpM
        lda RowB_E+1
        sec
        sbc TmpM
        bcs FP_Pos
        lda #0
FP_Pos: sta RowB_E+1
        sta RowB_O+1
FP_Ret: rts
FB_Back:                        ; the first row without: as it was
        dec FogSt
        lda FogSv
        sta DistE2A+1
        lda FogSv+1
        sta DistO2A+1
        lda FogSv+2
        sta SinPh2A+2
        sta SinPh2B+2
        lda Src2Wave
        bne FP_Ret
        lda FogSv+3
        sta SinPh2A+1
        sta SinPh2B+1
        rts
        .if * > DISTXB+27*256
        .error "FB_Ph is too long"
        .endif

        .BANK
        *= DISTXB+27*256+$A0
; Main loop.  The banks need a wave of their own: 1.5 (s(i) + s(2i+BANK_PH)) - 32, s a sine
; without the steps of the water's, 1..63.  That is one thick bank, a thin veil and the gaps
; between them, and the gaps are cut off flat, so that there the lake shows.  The wave of
; height 0 is 32 all over, and nothing uses it while there is mist: borrow it.
BANK_PH      = 40
BANK_LOW     = 34
BANK_HI      = 129              ; more, and the pixel loop's sums carry too early
BANK_DC      = 40               ; taken off the row's base again
FogWave:
        ldx PCur+P_MIST
        beq FW_Is
        ldx #1
FW_Is:  cpx FogUp
        beq FW_Ret
        stx FogUp
        txa
        bne FW_Up
        tay                     ; the mist is gone: as it was
        lda #32
FW_Dn:  sta WaveTabs,y
        sta WaveTabs+256,y
        iny
        bne FW_Dn
FW_Ret: rts
FW_Up:  ldy #127                ; the sine
FW_L:   lda SinScaled512,y      ; its half, 0..31..0
        sta TmpM
        clc
        adc #32
        sta WaveTabs,y
        lda #32
        sec
        sbc TmpM
        sta WaveTabs+128,y
        dey
        bpl FW_L
        jmp FW_Sum
        .if * > DISTXB+28*256
        .error "FogWave is too long"
        .endif

        .BANK
        *= DISTXB+30*256+$A0
FW_Sum: ldx #0
FW_S:   txa
        asl
        clc
        adc #BANK_PH
        tay
        lda WaveTabs,y
        clc
        adc WaveTabs,x
        sta TmpM
        lsr
        adc TmpM
        sec
        sbc #32
        bcc FW_Lo
        cmp #BANK_LOW
        bcs FW_Mid
FW_Lo:  lda #BANK_LOW
FW_Mid: cmp #BANK_HI
        bcc FW_Hi
        lda #BANK_HI
FW_Hi:  sta WaveTabs+256,x
        inx
        bne FW_S
FW_Cp:  lda WaveTabs+256,x
        sta WaveTabs,x
        inx
        bne FW_Cp
        rts
        .INCLUDE "art/koi4.asm"
        .if * > DISTXB+31*256
        .error "FW_Sum is too long"
        .endif
        .BANK
        *= DISTXB+31*256+$A0
        .INCLUDE "art/koi.asm"          ; the fish's second player
        .if * > DISTXB+32*256
        .error "koi.asm is too long"
        .endif

; For lift.asm: pixels of mist by height + scanline, for even heights and for odd ones;
; the 36 cells, counted from the last row but one; how high the mist gets there at most
        .BANK
        *= DISTXB+29*256+$A0
LiftPat:
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$00,$CC,$33,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
        .byte $00,$00,$00,$00,$00,$00,$00,$00,$00,$CC,$33,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF
FO_Rst:                         ; the end of FogLift: cells and glyphs as they were
        ldx #LIFT_N-1
FO_Bk:  ldy LiftCell,x
        lda SkyMap+LIFT_ROW,y
        sta SkyBuf+LIFT_ROW,y
        dex
        bpl FO_Bk
        ldx #160
        lda #0
FO_Wp:  sta LIFT_FONT-1,x
        dex
        bne FO_Wp
        ldx #127
FO_Dr:  lda BirdKeep,x
        sta LIFT_DROPS,x
        dex
        bpl FO_Dr
        rts
        .if * > DISTXB+30*256
        .error "LiftPat is too long"
        .endif
        .BANK
        *= DISTXB+28*256+$A0
LiftCell:
        .byte 0,1,2,3,4,5,34,35,36,37,38,39
        .byte 40,41,42,43,44,45,46,47,48,49,50,51
        .byte 68,69,70,71,72,73,74,75,76,77,78,79
LiftCap:
        .byte 16,16,16,15,14,12,12,14,15,16,16,16
        .byte 16,16,16,15,14,12,9,9,8,7,5,3
        .byte 3,5,7,8,9,9,12,14,15,16,16,16
; For life.asm: the fish's attitudes, first and second player
LF_AL:  .byte <FishPix,<[FishPix+24],<[FishPix+48],<[FishPix+72],<[FishPix+96]
LF_AH:  .byte >FishPix,>[FishPix+24],>[FishPix+48],>[FishPix+72],>[FishPix+96]
LF_BL:  .byte <FishB,<[FishB+24],<[FishB+48],<[FishB+72],<FishB4
LF_BH:  .byte >FishB,>[FishB+24],>[FishB+48],>[FishB+72],>FishB4
        .if * > DISTXB+29*256
        .error "LiftCell is too long"
        .endif
