; ====================================================================
; skater.asm - somebody skates on the frozen lake
; ====================================================================
; Once it has stopped snowing the players are free.  In the water 0 and 1 side by
; side are what is red, 2 and 3 on top of them the rest, 16 colour clocks by
; SKATE_H scanlines.  Where she goes and what she does is a table, SkTab.
;
; The ice is never computed again, so the track of her skates only has to be
; drawn once, and stays until the thaw.
; ====================================================================
; Vertical blank.  Carry set: she is here, no flakes please.
Skater: ldx SkSeg
        bne SK_Go
        lda PCur+P_SKATE
        beq SK_No
        dec PCur+P_SKATE        ; once
        dec PTgt+P_SKATE
        lda #208                ; just outside on the right
        sta SkHi
        lda #HORIZON+50-SKATE_H
        sta SkHi+1
        lda #79
        sta TrkX
        bne SK_New              ; always; X = 0
SK_No:  clc
        rts
SK_Go:  dec SkT
        bne SK_On
SK_New: lda SkTab,x             ; X = 4 more than where this one is
        sta SkT
        bne SK_Nx
        sta SkSeg
        beq SK_No               ; always
SK_Nx:  inx
        inx
        inx
        inx
        stx SkSeg
SK_On:  lda SkTab-3,x
        ldx #0
        jsr SK_Move
        ldx SkSeg
        lda SkTab-2,x
        ldx #1
        jsr SK_Move
        ldx SkSeg
        ldy SkTab-1,x           ; the four poses of what she is doing
        sty VTmp
        lda SkT
        lsr
        lsr
        cpy #SK_SPIN
        bcs SK_Fst
        lsr
        lsr
SK_Fst: and #3
        ora VTmp
        tay
        ldx SkAnim,y
        lda SkPoLo,x
        sta SK_Src+1
        lda SkPoHi,x
        sta SK_Src+2
        ldy SkHi+1
        dey                     ; an empty line above and below: she moves by
        sty VPtr                ; one at most
        lda LifeCnt             ; red in one frame, the rest in the next: NTSC
        and #1                  ; has no time for both
        asl
        tax
        beq SK_P
        lda #SKATE_H*2
        jsr SK_Plus
SK_P:   txa
        clc
        adc #>Player0
        sta VPtr+1
        txa                     ; where is this one, and how much of it is
        and #1                  ; still in the picture?
        asl
        asl
        asl
        adc SkHi
        sec
        sbc #200
        tay
        lda #$FF
        bcc SK_All
        cpy #8
        bcc SK_Cut
        lda #0
        beq SK_All              ; always
SK_Sh:  asl
SK_Cut: dey
        bpl SK_Sh
SK_All: sta SK_And+1
        ldy #0
        tya
        sta (VPtr),y
        iny
SK_Src: lda $FFFF,y             ; patched, and
SK_And: and #0                  ; patched
        sta (VPtr),y
        iny
        cpy #SKATE_H+1
        bne SK_Src
        lda #0
        sta (VPtr),y
        lda #SKATE_H
        jsr SK_Plus
        inx
        txa
        lsr
        bcs SK_P
        sec
        rts

SK_Plus:
        clc
        adc SK_Src+1
        sta SK_Src+1
        bcc SK_NC
        inc SK_Src+2
SK_NC:  rts
