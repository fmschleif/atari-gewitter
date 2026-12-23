; ====================================================================
; strike.asm - lightning hits the Fuji
; ====================================================================
; P_HIT arms it; the next strike the score calls for is the one.  All four
; bolts end in the Fuji.  It glows, white to dark red.  From the top down its
; pixels go out at random while sparks leave it, fall into the lake and splash
; there.  A spark is two scanlines of a player, drawn by OR and taken away by
; AND, so on its way it eats what still stands.
; ====================================================================
HIT_FALL     = 20               ; frames from the strike to the first spark
HIT_END      = 230

; Main loop, in place of MakeBolts: they start together and stay inside.
HitBolts:
        lda #0
        sta HitBolt
        lda #1
        sta HitT                ; and it begins to glow
        ldy #3
HB_L:   sty VSav
        lda HB_Min,y
        sta BoltMin
        lda HB_Max,y
        sta BoltMax
        lda HB_Lo,y
        sta HB_St+1
        lda HB_Hi,y
        sta HB_St+2
        lda #LOGO_X+15
        sta BoltX
        ldx #0
HB_P:   jsr BoltStep
HB_St:  sta Bolt0,x             ; patched
        inx
        cpx #BOLT_N
        bne HB_P
        ldy VSav
        dey
        bpl HB_L
        rts
VSav:   .byte 0
HB_Min: .byte LOGO_X+11,LOGO_X-2,LOGO_X+12,LOGO_X+4
HB_Max: .byte LOGO_X+21,LOGO_X+18,LOGO_X+34,LOGO_X+28
HB_Lo:  .byte <Bolt0,<Bolt1,<Bolt2,<Bolt3
HB_Hi:  .byte >Bolt0,>Bolt1,>Bolt2,>Bolt3

; Vertical blank.
StrikeTick:
        lda HitT
        bne KT_Go
        lda PCur+P_HIT
        beq KT_Ret
        dec PCur+P_HIT          ; once
        dec PTgt+P_HIT
        lda PCur+P_LOGO         ; nothing there to hit
        cmp #LOGO_UP
        bne KT_Ret
        lda #1                  ; the next bolt, which is up to the music
        sta HitBolt
KT_Ret: rts
KT_Go:  inc HitT
        lda HitT
        cmp #HIT_END
        bcc KT_On
        lda #0                  ; gone.  Moving it below the horizon wipes
        sta HitT                ; whatever is left
        lda #HIDDEN
        sta PCur+P_LOGO
        sta PTgt+P_LOGO
        rts
KT_On:  sec
        sbc #HIT_FALL
        bcc KT_Ret
; --- pixels go out: eight lines a frame, down to a front that sinks ---
        lsr
        sta VTmp2               ; half a scanline a frame
        ldy #8
KE_L:   lda RANDOM
        and #63
        cmp #LOGO_H
        bcs KE_N
        cmp VTmp2
        bcs KE_N
        tax
        lda RANDOM
        and Player0+LOGO_UP,x
        sta Player0+LOGO_UP,x
        lda RANDOM
        and Player1+LOGO_UP,x
        sta Player1+LOGO_UP,x
        lda RANDOM
        and Player2+LOGO_UP,x
        sta Player2+LOGO_UP,x
        lda RANDOM
        and Player3+LOGO_UP,x
        sta Player3+LOGO_UP,x
KE_N:   dey
        bne KE_L
; --- sparks: half of them each frame ---
        lda HitT
        and #1
        tax
KG_L:   lda GrAct,x
        bne KG_Fly
        lda HitT                ; one more, from the front?
        cmp #150
        bcs KG_NJ
        lda RANDOM
        and #7
        beq KG_New
KG_NJ:  jmp KG_N
KG_New: inc GrAct,x
        lda RANDOM
        and #31
        sta GrX,x
        lda VTmp2
        cmp #LOGO_H
        bcc KG_Fr
        lda #LOGO_H-1
KG_Fr:  clc
        adc #LOGO_UP
        sta GrYHi,x
        lda RANDOM              ; up at first, 0 to 2 scanlines a step
        sta GrVLo,x
        and #1
        eor #$FF
        sta GrVHi,x
        jmp KG_N
KG_Fly: lda #0
        jsr PutSpark
        lda GrVLo,x
        clc
        adc #44
        sta GrVLo,x
        bcc KG_V
        inc GrVHi,x
KG_V:   clc
        adc GrYLo,x
        sta GrYLo,x
        lda GrYHi,x
        adc GrVHi,x
        cmp #SPLIT_LINE+1       ; not into the clouds
        bcs KG_Top
        lda #SPLIT_LINE+1
KG_Top: sta GrYHi,x
        cmp #HORIZON-2
        bcs KG_Wet
        lda RANDOM              ; outwards
        and #3
        bne KG_Draw
        lda GrX,x
        beq KG_Draw
        cmp #31
        beq KG_Draw
        cmp #16
        bcs KG_Rt
        dec GrX,x
        bcc KG_Draw             ; always
KG_Rt:  inc GrX,x
KG_Draw:
        lda #1
        jsr PutSpark
        jmp KG_N
KG_Wet: lda #0
        sta GrAct,x
        lda GrX,x
        clc
        adc #LOGO_X-48
        lsr
        sta SpX
        lda RANDOM              ; near the far shore; now and then a ring
        and #7
        sta SpRow
        lda #2
        sta SpReq
KG_N:   inx
        inx
        cpx #GRAINS
        bcs KG_Ret
        jmp KG_L
KG_Ret: rts

; A = 1 draw, 0 wipe; X = spark, kept
PutSpark:
        sta VTmp
        stx VSav
        ldy GrYHi,x
        lda GrX,x
        lsr
        lsr
        lsr
        clc
        adc #>Player0           ; a player is a page
        sta VPtr+1
        lda #0
        sta VPtr
        lda GrX,x
        and #7
        tax
        lda VTmp
        beq PS_Off
        lda FlyPix,x
        ora (VPtr),y
        sta (VPtr),y
        iny
        lda FlyPix,x
        ora (VPtr),y
        jmp PS_St
PS_Off: lda FlyPix,x
        eor #$FF
        sta VTmp
        and (VPtr),y
        sta (VPtr),y
        iny
        lda VTmp
        and (VPtr),y
PS_St:  sta (VPtr),y
        ldx VSav
        rts

; Over what SpriteRegs has put there: embers.
GlowCols:
        lda HitT
        lsr
        lsr
        lsr
        tay
        ldx #SKY_ROWS-1
GC_L:   lda Heat,y
        cmp #$10
        bcc GC_Hue              ; carry clear: white has no hue to correct
        clc
        adc HueOfs
GC_Hue:
        cpy #4                  ; white hot does not flicker
        bcc GC_St
        sta VTmp
        lda RANDOM
        and #2
        eor VTmp
GC_St:  sta LogoTab,x
        dex
        bpl GC_L
        rts
