; ====================================================================
; stars.asm - the constellation at the end
; ====================================================================
; P_STAR stars out of STARS are lit, in the order of a table that gives nothing
; away: at first they are just stars.  The players of the Fuji carry them.  Two
; are looked at each frame and drawn or wiped, and now and then one that should
; shine is left out: they twinkle.  The first of the table is the last to go,
; and it falls into the lake: the first drop of the show.
; ====================================================================
STAR_TAIL    = 14               ; scanlines
STAR_ROW     = 18               ; where in the water it lands, and that is so many
STAR_LAND    = HORIZON-LOGO_UP+27 ; scanlines below where it was; must be even

; Vertical blank.  StarSt: 0 nothing, 1 they shine, from 2 on the last one falls.
StarTick:
        lda StarSt
        beq KS_Do
        jsr GildTick
KS_Do:
        ldx StarSt
        bne KS_On
        lda PCur+P_STAR
        beq KS_No
        inc StarSt
        jsr GildInit
        lda #$0C
KS_Col: ldx #SKY_ROWS-1
KS_Co2: sta StarCol,x
        dex
        bpl KS_Co2
KS_No:  rts
KS_On:  dex
        bne KS_Fall
        lda PCur+P_STAR
        bne KS_Two
        lda #2
        sta StarSt
        rts
KS_Two: jsr KS_One
KS_One: ldx StarAt
        dex
        bpl KS_In
        ldx #STARS-1
KS_In:  stx StarAt
        lda StarX,x
        sta GrX                 ; the strike's sparks are long out
        lda StarY,x
        clc
        adc #LOGO_UP
        sta GrYHi
        ldy RANDOM
        cpx PCur+P_STAR
        ldx #0
        bcs KS_Off
        lda Gilt                ; no holes in the gold
        bmi KS_Twi
        bne KS_Lit
KS_Twi: tya
        and #15
        beq KS_Off
KS_Lit:
        lda #1
        bne KS_Put              ; always
KS_Off: txa
KS_Put: jsr PutSpark            ; X stays 0
        lda LifeCnt             ; and a row at a time gets another shade
        and #7
        bne KS_No
        lda RANDOM
        and #7
        tay
        lda RANDOM
        and #7
        tax
        lda StarSh,y
        cmp #$10
        bcc KS_Wh
        adc HueOfs              ; carry is set
KS_Wh:  sta StarCol,x
        rts
StarSh: .byte $0E,$0A,$0C,$9B,$0E,$08,$9D,$99     ; the blue ones one less

; Two scanlines a frame, one clock to the right every eight.
KS_Fall:
        lda #LOGO_X+16          ; on over the water, where the fish have these
        sta WatHP
        lda #LOGO_X+24
        sta WatHP+1
        lda #$0E
        sta WatCol
        sta WatCol+1
        lda StarSt
        cmp #STAR_LAND
        bcs KS_Down
        jsr KS_At
        lda #1
        jsr PutSpark
KS_Wip: lda StarSt
        sec
        sbc #STAR_TAIL
        bcc KS_Next
        cmp #STAR_LAND
        bcs KS_End
        jsr KS_At
        txa
        jsr PutSpark
KS_Next:
        inc StarSt
        inc StarSt
        lda #$0E
        jmp KS_Col
KS_Down:
        bne KS_Wip              ; only once
        lda #[STAR0_X+STAR_LAND/8+LOGO_X-48]/2
        sta SpX
        lda #STAR_ROW
        sta SpRow
        lda #2
        sta SpReq
        bne KS_Wip              ; always
KS_End: lda #0
        sta StarSt
        rts

; A = scanlines below the top -> the spark's place, X = 0
KS_At:  tax
        clc
        adc #LOGO_UP-2
        sta GrYHi
        txa
        lsr
        lsr
        lsr
        clc
        adc #STAR0_X
        sta GrX
        ldx #0
        rts
