; ====================================================================
; sound.asm
; ====================================================================
; POKEY. Four channels, and the CPU only writes registers.
;
; Channel 1 is the rain bed, 2 the drops' plop, 3 the ticks of the splashes,
; 4 the thunder.
; music.asm shares them, see there.
; ====================================================================


; ==================================================
; Sound.  POKEY runs the oscillators; these routines only set registers.
; ==================================================
; Used by the sound, the storm and the bolt.  Kept separate from RandSeed
; so that enabling any of them cannot shift the rain pattern.
SoundRnd:
        lda SndSeed
        asl
        bcc SR_1
        eor #$1D
SR_1:   sta SndSeed
        rts

SoundInit:
        lda #0
        sta AUDCTL              ; 64 kHz base clock, four separate channels
        sta AUDC1
        sta AUDC2
        sta AUDC3
        sta AUDC4               ; we never use it - make sure nothing else left
        sta Ch2Vol
        sta Ch3Vol
        sta TickCnt
        lda #$3C
        sta SndSeed
        rts

; once per frame
SoundUpdate:
        lda MusOn
        beq SU_Rain
        cmp #3                  ; the moonlight has channels 1, 3 and 4
        bne SU_Ch2
        lda #0                  ; the storm music has all but 1, and on that
        sta Ch2Vol              ; rain and thunder take turns
        lda RumbleCnt
        beq SU_Wet
        lsr
        lsr
        cmp #RUMBLE_VMAX
        bcc SU_Rum
        lda #RUMBLE_VMAX
SU_Rum: ora #$80
        sta AUDC1
        jsr SoundRnd
        and #63
        clc
        adc #RUMBLE_FBASE
        sta AUDF1
        rts
SU_Wet: ldx PCur+P_RAIN
        lda HissFrq,x
        sta AUDF1
        lda HissVol,x
        ora #$80
        sta AUDC1
        rts
SU_Rain:
        ldx PCur+P_RAIN
        lda HissVol,x
        bne SU_Hiss
        sta AUDC1               ; level 0: silence
        beq SU_Ch2              ; always
SU_Hiss:
        ldx RumbleCnt           ; duck the bed so the thunder can be heard
        beq SU_NoDuck           ; - which is what a mixer would do
        sec
        sbc #HISS_DUCK
        bcs SU_NoDuck
        lda #0
SU_NoDuck:
        ora #$80                ; 17-bit poly = white noise
        sta AUDC1
        lda FrameCnt            ; nudge the pitch now and then, not every
        and #7                  ; frame, or it warbles
        bne SU_Ch2
        jsr SoundRnd
        and #3
        ldx PCur+P_RAIN
        clc
        adc HissFrq,x           ; heavier rain also sounds brighter
        sta AUDF1
SU_Ch2:
        ldx FishSn              ; a fish: a breath of noise out of the water, a
        beq SU_Drop             ; longer, darker one into it
        ldy DawnAt              ; by day it is silent: the tune needs the channel
        bne SU_FsN
        lda FishF-1,x
        sta AUDF2
        lda FishC-1,x
        sta AUDC2
        and #$0F
        sta Ch2Vol              ; music keeps off
        bne SU_FsN
        ldx #1                  ; over
SU_FsN: dex
        stx FishSn
        jmp SU_Ch3
SU_Drop:
        lda Ch2Vol
        beq SU_Ch3
        lda Ch2Frq              ; slide the pitch up (AUDF down)
        sec
        sbc #DROP_SLIDE
        bcs SU_C2F
        lda #0
SU_C2F:
        cmp #DROP_FMIN
        bcs SU_C2G
        lda #DROP_FMIN
SU_C2G:
        sta Ch2Frq
        sta AUDF2
        lda Ch2Vol              ; fast decay
        sec
        sbc #DROP_DECAY
        bcs SU_C2V
        lda #0
SU_C2V:
        sta Ch2Vol
        cmp #DROP_VOL0-DROP_DECAY
        bcc SU_C2T
        ora #$80                ; first frame: noise, the impact click
        bne SU_C2S              ; always, volume >= 8
SU_C2T:
        ora #$A0                ; then a pure tone gliding upward
SU_C2S:
        sta AUDC2
SU_Ch3:
        lda MusOn
        bne SU_Ch4              ; all but the thunder
        lda Ch3Vol
        beq SU_Ch4              ; NOT SU_Ret - channel 4 still needs servicing
        sec
        sbc #2
        bcs SU_C3V
        lda #0
SU_C3V:
        sta Ch3Vol
        ora #$80                ; a short noise tick, not a tone
        sta AUDC3
SU_Ch4:
        lda RumbleCnt
        beq SU_Ret
        lsr                     ; volume falls as the count runs down
        lsr
        cmp #RUMBLE_VMAX
        bcc SU_C4V
        lda #RUMBLE_VMAX        ; leave the mixer some headroom
SU_C4V:
        ora #$80                ; 17-bit poly, very low: a rumble
        sta AUDC4
        jsr SoundRnd
        and #63
        clc
        adc #RUMBLE_FBASE
        sta AUDF4
SU_Ret:
        rts

; a quiet tick, but only for every 4th splash
SoundTick:
        inc TickCnt
        lda TickCnt
        and #3
        bne ST_Ret
        jsr SoundRnd
        and #15
        clc
        adc #20                 ; short and noisy, but not shrill
        sta AUDF3
        lda #3
        sta Ch3Vol
ST_Ret: rts

; Both indexed by rain level.
;
; The bed was still dominating at low levels even at volume 1, which is the
; quietest POKEY can be without silence.  Volume was only half the problem:
; the noise sat at AUDF 3..6, i.e. 4.6-8 kHz, which is the band the ear is
; most sensitive to, so it read far louder than its nominal level.  Pitching
; it down does more for perceived loudness than any volume change could.
;
; Level 1 is now silent.  Light rain in the real world is separate drops,
; not a continuous rush - the hiss should only arrive once it is actually
; coming down.  That also matches the visuals, where level 1 is splash-only.
;
;   level     1     2     3     4     5
;   AUDF     --    26    20    15    11
;   Hz       --  1185  1524  2000  2667
;   volume    0     1     2     3     4
HissVol:    .byte 0,0,1,2,3,4
HissFrq:    .byte 0,30,26,20,15,11

; 8-bit LFSR
Rnd:
        lda RandSeed
        asl
        bcc RND_1
        eor #$1D
RND_1:  sta RandSeed
        rts

