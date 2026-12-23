; ====================================================================
; storm.asm - when lightning strikes, and the path it takes
; ====================================================================
; UpdateStorm runs in the main loop and decides, StormTick counts; StormFrame runs in the
; vertical blank and turns the decision into what this one frame shows.
; The paths are written once, before FlashCnt makes them visible.
; ====================================================================
; Vertical blank, every TICK frames, so that flicker and thunder keep time
; however long the water takes.
StormTick:
        lda FlashCnt
        beq US_F0
        dec FlashCnt
US_F0:  lda RumbleCnt
        beq US_R0
        dec RumbleCnt
US_R0:  lda ThunderDly
        beq US_T0
        dec ThunderDly
        bne US_T0
        ldx StrikeLv
        lda RumbleLen,x
        sta RumbleCnt
US_T0:  lda StormTimer
        beq US_TR
        dec StormTimer
US_TR:  rts

UpdateStorm:
        lda StrikeNow
        bne US_Now
        lda PCur+P_STORM
        beq US_No
        lda MusOn               ; the storm music strikes when it wants to
        cmp #3
        beq US_No
        lda StormTimer
        beq US_Now
US_No:  rts
US_Now:
        lda PCur+P_RAIN         ; heavier rain, bigger strikes; one asked
        cmp #3                  ; for in fine weather is still worth seeing
        bcs US_Lv
        lda #3
US_Lv:  sta StrikeLv
        tax
        lda FlashBias,x         ; two hits with a gap, then a decay; read
        sta FlashSeq+7          ; from the top down
        sta FlashSeq+6
        sta FlashSeq+4
        lsr
        sta FlashSeq+3
        lsr
        sta FlashSeq+2
        lsr
        sta FlashSeq+1
        lda #0
        sta FlashSeq+5
        sta FlashSeq+0

        jsr SoundRnd            ; sheet lightning now and then, and nothing
        and #$70                ; else while the storm is still far off
        sta StrikeKind
        ldx PCur+P_STORM
        dex
        bne US_Not1
        stx StrikeKind
US_Not1:
        lda StrikeNow
        beq US_Path
        sta StrikeKind
        lda #0
        sta StrikeNow
US_Path:
        lda PCur+P_STORM        ; the first one near by puts the light out
        cmp #2
        bcc US_Lamp
        lda #0
        sta PCur+P_WIN
        sta PTgt+P_WIN
US_Lamp:
        lda StrikeKind
        beq US_Lit
        jsr MakeBolts
        ldx HitT                ; light before sound, unless it is right here
        dex
        txa
        beq US_Near
        jsr SoundRnd
        and #15
        adc #5
US_Near:
        clc
        adc #1
        sta ThunderDly
US_Lit: lda #FLASH_LEN
        sta FlashCnt
        jsr SoundRnd
        ldx PCur+P_STORM
        cpx #3
        bcc US_Slow
        and #15                 ; the climax: hardly a pause
        adc #11
        bne US_Set              ; always
US_Slow:
        and #31
        ldx StrikeLv
        clc
        adc StormGap,x
US_Set: sta StormTimer
US_Ret: rts
; indexed by StrikeLv, 3..5
StormGap    = *-3
        .byte 66,48,30
FlashBias   = *-3
        .byte 14,18,22          ; small: only half the rows are redrawn per
                                ; pass, and a big step shows as a comb.  The
                                ; flash itself is the water turning grey.
RumbleLen   = *-3
        .byte 28,40,56

; A bolt never moves more than its own width - two colour clocks - from one
; entry to the next, or it would fall apart into blocks.  It keeps going one
; way and now and then turns, which is what makes a kink rather than a wobble.
MakeBolts:
        lda HitBolt
        beq MB_Any
        jmp HitBolts
MB_Any: lda #BOLT_XMIN
        sta BoltMin
        lda #BOLT_XMAX
        sta BoltMax
        jsr SoundRnd
        and #63
        adc #90
        sta BoltX
        ldx #0
MB_0:   jsr BoltStep
        sta Bolt0,x
        inx
        cpx #BOLT_N
        bne MB_0
        jsr SoundRnd            ; a branch: leaves the trunk part way down,
        and #15                 ; heading the other way
        adc #6
        tax
        lda Bolt0,x
        sta BoltX
        lda BoltDir
        eor #$FF
        sta BoltDir
        lda #0
        stx TmpX
        ldy #0
MB_P1:  sta Bolt1,y             ; not there above the fork
        iny
        cpy TmpX
        bne MB_P1
MB_1:   jsr BoltStep
        sta Bolt1,x
        inx
        cpx #BOLT_N-4           ; and it dies out before the ground
        bcc MB_1
        lda #0
MB_E1:  sta Bolt1,x
        inx
        cpx #BOLT_N
        bne MB_E1

        lda PCur+P_STORM        ; two more at the climax
        cmp #3
        beq MB_Multi
        ldx #BOLT_N-1
        lda #0
MB_P2:  sta Bolt2,x
        sta Bolt3,x
        dex
        bpl MB_P2
        rts
MB_Multi:
        lda #64
        sta BoltX
        ldx #0
MB_2:   jsr BoltStep
        sta Bolt2,x
        inx
        cpx #BOLT_N
        bne MB_2
        lda #190
        sta BoltX
        ldx #0
MB_3:   jsr BoltStep
        sta Bolt3,x
        inx
        cpx #BOLT_N
        bne MB_3
        rts

; -> A = BoltX, one step further.  X is kept.
BoltStep:
        jsr SoundRnd
        sta TmpM
        and #$38                ; one in eight: turn
        bne BS_Go
        lda BoltDir
        eor #$FF
        sta BoltDir
BS_Go:  lda TmpM
        and #3
        cmp #3
        bne BS_Ok
        lda #2                  ; 0, 1, 2, 2
BS_Ok:  bit BoltDir
        bmi BS_L
        clc
        adc BoltX
        cmp BoltMax
        bcc BS_St
        lda #$FF
        sta BoltDir
        lda BoltMax
        sbc #1
        bne BS_St
BS_L:   sta TmpM
        lda BoltX
        sec
        sbc TmpM
        cmp BoltMin
        bcs BS_St
        lda #0
        sta BoltDir
        lda BoltMin
BS_St:  sta BoltX
        rts

; Vertical blank: Flash = 0 dark, 1 full, 2 fading, 3 sheet; BoltLit; and
; whether the sky's busy loop is needed.
StormFrame:
        lda #0
        sta Flash
        sta BoltLit
        ldx FlashCnt
        beq SF_Kern
        lda FlashSeq,x
        beq SF_Kern
        ldy StrikeKind
        beq SF_Sheet
        inc BoltLit
        cpx #4                  ; the hits, or the decay after them
        lda #1
        bcs SF_Fl
        lda #2
        bne SF_Fl               ; always
SF_Sheet:
        lda #3
SF_Fl:  sta Flash
SF_Kern:
        lda #0
        sta RainMask
        ldx PCur+P_STORM
        cpx #3
        bne SF_NoR
        ldx HitT                ; once hit it glows instead
        bne SF_NoR
        dec RainMask            ; $FF
        lda #1
SF_NoR: ora BoltLit
        sta Kernel
        rts
