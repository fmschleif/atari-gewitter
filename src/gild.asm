; ====================================================================
; gild.asm - shooting stars, and one that turns the constellation to gold
; ====================================================================
; While the constellation is up the sky has a busy loop of its own.  Every two
; scanlines it sets a colour for the sky, one for the Fuji and the places of the
; four missiles, which are solid from top to bottom: whatever is to shine is an
; entry in one of the bolts' tables.  SpriteRegs, which is early enough on NTSC too, does the
; rest: widths, first line, reflection.  Missiles 2 and 3 are the
; heads and tails of shooting stars, 0 and 1 the diamonds.
; P_METEOR 1 sends one across the sky, 2 the one that hits.  Where it hits,
; P_GILD begins to grow: so many entries up and down from there all is gold.
; ====================================================================
SkyV         = BirdBuf          ; no birds at night
GoldV        = SkyV+BOLT_N
GILD_AT      = 13               ; the entry that is hit
GILD_X       = LOGO_X+20
GILD_ALL     = 17               ; P_GILD for all of it
MET_TAIL     = 8
LOGO_ROWS    = 28               ; entries down to where the window is

; --- the loop, from DLI_Split.  A and X are saved ---
QK_Kernel:
        lda #$40                ; our own rows would interrupt us
        sta NMIEN
        tya
        pha
        lda #$0E
        sta COLPF3
QK_L:   ldx VCOUNT
QK_W:   cpx VCOUNT              ; it counts in the border: the sky's colour
        beq QK_W                ; is set before the line begins
        ldx VCOUNT
        lda SkyV-SKYV0,x
        sta COLBK
        lda GoldV-SKYV0,x
        sta COLPM0
        sta COLPM1
        sta COLPM2
        sta COLPM3
        lda Bolt0-SKYV0,x
        sta HPOSM0
        lda Bolt1-SKYV0,x
        sta HPOSM1
        lda Bolt2-SKYV0,x
        sta HPOSM2
        lda Bolt3-SKYV0,x
        sta HPOSM3
        cpx #SKYV0+LOGO_ROWS-1
        bcc QK_L
QK_V:   cpx VCOUNT
        beq QK_V
        ldx VCOUNT
        lda SkyV-SKYV0,x
        sta COLBK
        lda GoldV-SKYV0,x
        sta COLPM0
        sta COLPM1
        sta COLPM2
        sta COLPM3
        lda WinCol              ; the window has that colour register
        sta COLPF3
        lda #0
        sta HPOSM0
        sta HPOSM1
        sta HPOSM2
        sta HPOSM3
        cpx #SKYV1
        bcc QK_V
        jmp DK_End

; --- vertical blank, once: clear the tables ---
GildInit:
        ldx #BOLT_N*2-1
        lda #0
QI_L:   sta Bolt0,x
        sta Bolt2,x
        dex
        bpl QI_L
        ldx #GildEnd-MetE-1
QI_V:   sta MetE,x
        dex
        bpl QI_V
        rts

; --- vertical blank, while the constellation is up ---
GildTick:
        lda PCur+P_METEOR
        beq QT_NoM
        tax
        lda #0                  ; once
        sta PCur+P_METEOR
        sta PTgt+P_METEOR
        dex
        beq QT_Any
        lda #GILD_AT            ; slot 0: this is the one
        sta MetL
        lda #GILD_X+GILD_AT*4
        sta MetX
        lda #$FC
        sta MetD
        lda #1
        sta MetE
        bne QT_NoM              ; always
QT_Any: lda RANDOM
        and #7
        tay
        iny
        sty MetE+1
        tya
        clc
        adc #13
        sta MetL+1
        lda RANDOM
        and #127
        adc #60
        sta MetX+1
        ldy #4                  ; towards the middle
        cmp #124
        bcc QT_Dir
        ldy #$FC
QT_Dir: sty MetD+1
QT_NoM: lda LifeCnt             ; the one that hits takes its time
        lsr
        bcs QT_One
        ldx #0
        jsr Meteor
QT_One: ldx #1
        jsr Meteor
        jsr Diamond
        jsr GildLines
; --- the colours, every other entry each frame ---
        lda LifeCnt
        and #1
        tax
QC_Ent: txa
        asl
        tay
        lda LineCol+SKY_OFS+CLOUD_ROWS*8,y
        sta SkyV,x
        jsr GildDist
        cmp PCur+P_GILD
        bcs QC_Star
        adc #2
        cmp PCur+P_GILD         ; the front is white
        bcc QC_Gold
        lda PCur+P_GILD
        cmp #GILD_ALL
        beq QC_Gold
        lda #$0E
        bne QC_Set              ; always
QC_Gold:
        lda WobPh               ; and the sheen wanders down
        lsr
        lsr
        eor #$FF
        sta VTmp
        txa
        clc
        adc VTmp
        and #15
        tay
        lda GoldSeq,y
        jmp QC_Set
QC_Star:
        ldy RowOfV,x
        lda StarCol-CLOUD_ROWS,y
QC_Set: sta GoldV,x
        inx
        inx
        cpx #BOLT_N
        bcc QC_Ent
QT_Ret: rts

; X = entry -> A = how far from where it was hit
GildDist:
        txa
        sec
        sbc #GILD_AT
        bcs QT_Ret
        eor #$FF
        adc #1
        rts

; X = 0 or 1, a shooting star one entry further.  MetE is the entry of its head
; plus 1, up to MetL; then the tail follows.
Meteor: lda MetE,x
        beq QT_Ret
        inc MetE,x
        clc
        adc MetOfs,x
        tay
        sec
        lda MetE,x
        sbc #1
        cmp MetL,x
        beq QM_Hit
        bcs QM_Wip
QM_Drw: lda MetX,x
        sta Bolt2-1,y
        clc
        adc MetD,x
        sta MetX,x
QM_Wip: lda MetE,x              ; wipe the end of the tail
        sec
        sbc #MET_TAIL+2
        bcc QT_Ret
        lda #0
        sta Bolt2-1-MET_TAIL,y
        lda MetL,x
        clc
        adc #MET_TAIL+1
        cmp MetE,x
        bcs QT_Ret
        lda #0
        sta MetE,x
        rts
QM_Hit: cpx #0
        bne QM_Drw
        lda #GILD_ALL
        sta PTgt+P_GILD
        lda #3
        sta PRate+P_GILD
        lda #1
        sta PCnt+P_GILD
        sta PCur+P_GILD
        sta Gilt
        bne QM_Drw              ; always
MetOfs: .byte 0,BOLT_N

; Six lines of the Fuji a frame, at random: near enough they get more pixels,
; too far away they lose some.
GildLines:
        lda Gilt
        beq QL_Ret
        bmi QL_Ret              ; all over
        lda #6
        sta VTmp2
QL_L:   jsr GildLine
        dec VTmp2
        bne QL_L
        lda PCur+P_GILD         ; none left: wipe what chance has forgotten.
        bne QL_Ret              ; The stars come back by themselves
        inc Gilt
        lda Gilt
        sec
        sbc #127-LOGO_H
        bcc QL_Ret
        tay
        lda #0
        sta Player0+LOGO_UP,y
        sta Player1+LOGO_UP,y
        sta Player2+LOGO_UP,y
        sta Player3+LOGO_UP,y
QL_Ret: rts

GildLine:
        lda RANDOM
        and #63
        cmp #LOGO_H
        bcs QL_Ret
        tay
        lsr
        tax
        inx
        jsr GildDist
        cmp PCur+P_GILD
        bcs QL_Less
        lda RANDOM
        and Logo0,y
        ora Player0+LOGO_UP,y
        sta Player0+LOGO_UP,y
        lda RANDOM
        and Logo1,y
        ora Player1+LOGO_UP,y
        sta Player1+LOGO_UP,y
        lda RANDOM
        and Logo2,y
        ora Player2+LOGO_UP,y
        sta Player2+LOGO_UP,y
        lda RANDOM
        and Logo3,y
        ora Player3+LOGO_UP,y
        sta Player3+LOGO_UP,y
        rts
QL_Less:
        lda RANDOM
        and Player0+LOGO_UP,y
        sta Player0+LOGO_UP,y
        lda RANDOM
        and Player1+LOGO_UP,y
        sta Player1+LOGO_UP,y
        lda RANDOM
        and Player2+LOGO_UP,y
        sta Player2+LOGO_UP,y
        lda RANDOM
        and Player3+LOGO_UP,y
        sta Player3+LOGO_UP,y
        rts

; Four of the stars flare up at a time, one of the four each frame: a dot, a
; cross, a cross with a long stem, and back.  In all that gold they are the
; diamonds.  Missile 1 is of double width: the arms are six clocks across.
Diamond:
        lda LifeCnt
        and #3
        tax
        ldy DiaE,x
        lda DiaT,x
        beq QD_New
        inc DiaT,x
        cmp #1
        beq QD_Crs
        cmp #2
        beq QD_Lng
        cmp #5
        bcc QD_Ret
        beq QD_Sht
        cmp #6
        beq QD_Dot
        lda #0                  ; gone
        sta DiaT,x
        beq QD_Mid              ; always
QD_Lng: lda DiaX,x
        bne QD_Stm              ; always
QD_Sht: lda #0
QD_Stm: sta Bolt0-2,y
        sta Bolt0+2,y
        rts
QD_Crs: lda DiaX,x
        sta Bolt0-1,y
        sta Bolt0+1,y
        sta Bolt1,y
        sec
        sbc #2
QD_Mid: sta Bolt0,y
        rts
QD_Dot: lda #0
        sta Bolt0-1,y
        sta Bolt0+1,y
        sta Bolt1,y
        lda DiaX,x
        bne QD_Mid              ; always
QD_New: lda PCur+P_GILD
        cmp #GILD_ALL
        bcc QD_Ret
        lda RANDOM
        and #31
        tay
        lda StarX,y
        clc
        adc #LOGO_X
        sta DiaX,x
        lda StarY,y
        lsr
        tay
        iny
        cpy #2
        bcc QD_Ret
        cpy #LOGO_ROWS-2
        bcs QD_Ret
        lda Bolt0-2,y           ; is there room, now and when others grow?
        ora Bolt0-1,y
        ora Bolt0,y
        ora Bolt0+1,y
        ora Bolt0+2,y
        bne QD_Ret
        tya
        sta DiaE,x
        inc DiaT,x
        lda DiaX,x
        bne QD_Mid              ; always
QD_Ret: rts
