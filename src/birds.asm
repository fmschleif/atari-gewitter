; ====================================================================
; birds.asm - cranes cross the sun at dawn and at dusk
; ====================================================================
; Six birds in a skewed V, black like the hills.  They are characters, because
; the playfield is in front of the players and so of the sun.  Two rows of seven
; cells, 28 by 16 colour clocks by scanlines, are the picture; it goes left a
; clock every four frames.  There is no rain in fine weather, so the drops' glyphs
; are free: they are kept in the meantime and put back.
; ====================================================================
BIRD_COLS    = 7
BIRD_GLYPH   = RAIN_GLYPH
BIRD_FONT    = SkyFont+BIRD_GLYPH*8
BIRD_BYTES   = BIRD_COLS*16
FLOCK        = 6
BirdPose     = BirdKeep+BIRD_BYTES
BirdLn       = BirdPose+1

; Vertical blank: a step is due every four frames.
BirdTick:
        lda BirdP               ; left edge + 28, 0: nobody there
        ora PCur+P_BIRD
        beq BI_No
        lda WobPh
        and #3
        bne BI_No
        inc BirdGo
BI_No:  rts

; Main program, between two rows of the water, so that no step comes late.
Birds:  dec BirdGo
        lda BirdP
        bne BI_Fly
        lda PCur+P_BIRD
        beq BI_No
        dec PCur+P_BIRD         ; once
        dec PTgt+P_BIRD
        lda PCur+P_RAIN         ; somebody makes rain by hand: not today
        bne BI_No
        ldx #BIRD_BYTES-1
BI_Keep:
        lda BIRD_FONT,x
        sta BirdKeep,x
        dex
        bpl BI_Keep
        lda #188
        sta BirdP
BI_Fly: dec BirdP
        ldx #BIRD_BYTES-1       ; the picture is made where nobody sees it
        lda #0
BI_Clr: sta BirdBuf,x
        dex
        bpl BI_Clr
        ldx #FLOCK-1
BI_Bird:
        stx BI_X+1
        lda LifeCnt             ; each beats its wings in its own time
        lsr
        lsr
        lsr
        clc
        adc BI_Ph,x
        and #3
        tay
        lda BI_Pose,y
        sta BirdPose
        lda BirdP
        and #3
        clc
        adc BI_Dx,x
        tay
        and #3                  ; clocks into the cell
        asl
        asl
        adc BirdPose
        sta BirdPose                ; -> its four lines
        tya
        and #$FC                ; cell * 16
        asl
        asl
        adc BI_Dy,x
        tax
        ldy BirdPose
        lda #4
        sta BirdLn
BI_Ln:  lda BirdBuf,x
        ora BirdL,y
        sta BirdBuf,x
        lda BirdBuf+16,x
        ora BirdR,y
        sta BirdBuf+16,x
        inx
        iny
        dec BirdLn
        bne BI_Ln
BI_X:   ldx #0                  ; patched
        dex
        bpl BI_Bird
BI_Beam:
        lda VCOUNT              ; not while the beam is there
        sec
        sbc #SPLIT_LINE/2-14
        cmp #24
        bcc BI_Beam
        ldx #BIRD_BYTES-1
BI_Show:
        lda BirdBuf,x
        sta BIRD_FONT,x
        dex
        bpl BI_Show
        lda BirdP
        lsr
        lsr
        sec
        sbc #BIRD_COLS          ; the cell on the left, may be off the screen
        tax
        ldy #BIRD_GLYPH
BI_Cell:
        cpx #40
        bcs BI_Off
        tya
        sta SkyBuf,x
        ora #1
        sta SkyBuf+40,x
BI_Off: inx
        iny
        iny
        cpy #BIRD_GLYPH+BIRD_COLS*2
        bne BI_Cell
        cpx #40                 ; behind them the sky as it was, less the stars
        bcs BI_Gone
        lda SkyMap,x
        jsr DN_Star
        sta SkyBuf,x
        lda SkyMap+40,x
        jsr DN_Star
        sta SkyBuf+40,x
BI_Gone:
        lda BirdP
        bne BI_Ret
        ldx #BIRD_BYTES-1
BI_Back:
        lda BirdKeep,x
        sta BIRD_FONT,x
        dex
        bpl BI_Back
BI_Ret: rts
BI_Dx:  .byte 0,6,12,18,7,14
BI_Dy:  .byte 7,4,2,0,9,12
BI_Ph:  .byte 0,1,3,2,2,1
BI_Pose: .byte 0,16,32,16       ; wings up, level, down, level
