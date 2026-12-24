; ====================================================================
; music.asm - the player.  Vertical blank, every frame.
; ====================================================================
; P_MUSIC starts tune 1 to 6 from the beginning whenever it changes to it.
;
; 1 and 2, moonlight, 4, the shepherds' song at dawn, 5, Vivaldi's winter, and
; 6, the end:
;   channel 1     triplets, in 5 plucked sixteenths
;   channel 2     the tune.  While that rests: the upper octave of the bass
;                 when it is struck, and otherwise the triplet note before
;                 this one, still ringing - the piano's pedal.  A raindrop
;                 may take the channel for a moment
;   channels 3+4  bass, joined to 16 bits: eight are not enough down there
;                 Thunder, if somebody calls for it, takes them back
; 3, the storm: see MusicStorm
;
; SoundUpdate knows which channels are taken.
;
; Each voice is a note and an age; the envelope tables turn age into volume,
; struck and dying away, like a piano's.
; ====================================================================
MusicTick:
        lda PCur+P_MUSIC
        cmp MusOn
        beq MT_Same
        sta MusOn
        tax
        bne MT_Start
        stx AUDC1               ; off: hand the channels back
        stx AUDC2
        stx AUDC3
        stx AUDC4
        stx AUDCTL
MT_Ret: rts
MT_Start:
        lda #0
        sta MusFrm
        sta MusUnit
        sta MusBeat
        sta MelPos
        sta MelLeft
        lda #$FF
        sta ArpAge
        sta MelAge
        sta BassAge
        sta ArpCh
        sta EchoAge
        cpx #3
        bne MT_Aims
        jmp MS_Start
MT_Aims:
        cpx #4
        bcc MT_Col
        dex                     ; storm has no column
MT_Col: ldy #5                  ; aim the three readers at this tune
MT_Aim: lda TuneTab-1,x
        sta MusPtr,y
        inx
        inx
        inx
        inx
        inx
        dey
        bpl MT_Aim
        jmp MT_Unit
MT_Same:
        tax
        beq MT_Ret
        cmp #3
        bne MT_Quiet
        jmp MusicStorm
MT_Quiet:
        inc MusFrm
        ldx MusOn
        lda MusFrm
        cmp TickLen-1,x
        bcs MT_Beat
        jmp MT_Play
MT_Beat:
        lda #0
        sta MusFrm
        inc MusUnit
        lda MusUnit
        cmp #12
        bne MT_Unit
        lda #0
        sta MusUnit
        lda ArpCh               ; never past the end mark: what follows it in
        cmp #254                ; memory is not music
        beq MT_Unit
        inc MusBeat

MT_Unit:                        ; 12 to a beat
        ldx MusUnit             ; triplets fall on 0, 4 and 8, sixteenths on
        lda MusOn               ; 0, 3, 6 and 9
        cmp #5
        bne MT_Trip
        inc ArpAge              ; plucked: dies away faster, and stays at 255:
        bne MT_PlA              ; 0 would strike it once more
        dec ArpAge
MT_PlA: inc EchoAge
        bne MT_PlE
        dec EchoAge
MT_PlE:
        txa
        ora #16
        tax
MT_Trip:
        lda ArpGrid,x
        bmi MT_Mel
        sta ArpStep
        bne MT_Arp
        ldy MusBeat
        lda (ArpPtr),y
        sta ArpCh
        cmp #254
        beq MT_Mel              ; the end: let it ring
        tya
        lsr                     ; a new half bar?
        bcs MT_Arp
        tay
        lda (BassPtr),y
        cmp #$FF
        beq MT_Arp
        sta BassNote
        lda #0
        sta BassAge
MT_Arp: lda ArpCh
        cmp #254
        bcs MT_Mel              ; rest
        lda ArpNote             ; the last one rings on
        sta EchoNote
        lda ArpAge
        sta EchoAge
        lda ArpSoft
        sta EchoSoft
        ldx #0
        lda ArpStep
        beq MT_Hard
        ldx #32
MT_Hard:
        stx ArpSoft
        clc
        adc ArpCh
        tax
        lda Chords,x
        sta ArpNote
        lda #0
        sta ArpAge
MT_Mel: lda MelLeft
        beq MT_Next
        dec MelLeft
        bne MT_Play
MT_Next:
        ldy MelPos
        lda (MelPtr),y
        cmp #254
        beq MT_Play
        ldx #0
        bcs MT_Rest
        ldx #1
        sta MelNote
        lda #0
        sta MelAge
MT_Rest:
        stx MelOn
        iny
        lda (MelPtr),y
        sta MelLeft
        iny
        sty MelPos

MT_Play:
        lda ArpAge
        lsr
        cmp #32
        bcc MP_A
        lda #31
MP_A:   clc
        adc ArpSoft
        tay
        ldx ArpNote
        lda NoteF,x
        sta AUDF1
        lda EnvArp,y
        ora #$A0
        sta AUDC1
        lda Ch2Vol              ; a drop is sounding
        bne MP_NoM
        lda MelOn
        beq MP_Fill
        lda MelAge
        lsr
        lsr
        tay
        ldx MelNote
        lda NoteF,x
        sta AUDF2
        lda EnvMel,y
        ora #$A0
        sta AUDC2
        bne MP_NoM              ; always
MP_Fill:
        lda BassAge
        cmp #48
        bcs MP_Ped
        ldx BassNote
        ldy OctF,x
        beq MP_Ped
        sty AUDF2
        lsr
        lsr
        tay
        lda EnvBass,y
        ora #$A0
        sta AUDC2
        bne MP_NoM              ; always
MP_Ped: lda EchoAge
        lsr
        cmp #32
        bcc MP_E
        lda #31
MP_E:   clc
        adc EchoSoft
        tay
        ldx EchoNote
        lda NoteF,x
        sta AUDF2
        lda EnvArp,y
        ora #$A0
        sta AUDC2
MP_NoM: lda RumbleCnt
        beq MP_B
        lda #0
        sta AUDCTL
        sta AUDC3
        beq MP_Age              ; always
MP_B:   lda #$28                ; 3+4 joined, clocked at 1.79 MHz
        sta AUDCTL
        lda BassAge
        lsr
        lsr
        tay
        ldx BassNote
        lda BassLo,x
        sta AUDF3
        lda BassHi,x
        sta AUDF4
        jsr FishDive            ; AUDC3
        lda EnvBass,y
        ora #$A0
        sta AUDC4
MP_Age: ldx #3
MP_G:   inc ArpAge,x
        bne MP_G1
        dec ArpAge,x            ; stays at 255
MP_G1:  dex
        bpl MP_G
        rts

; --------------------------------------------------------------------
; The storm.  Channel 1 stays with the weather, rain or thunder; 2 is the
; right hand, 3+4 the left.  A step is a sixteenth, 8 frames:
;   bits 0-5  note, 62 = hold, 63 = rest; bit 6: a chord from Rolls
;   bit 7     lightning on the next step
; --------------------------------------------------------------------
STEP_LEN = 8
STEPS    = 12*16
MS_Start:
        lda #0
        sta AUDC3
        sta MusBeat             ; here: the step
        sta RollOn
        lda #$28
        sta AUDCTL
        bne MS_Step             ; always
MusicStorm:
        inc MusFrm
        lda MusFrm
        cmp #STEP_LEN
        bcc MS_Play
        lda #0
        sta MusFrm
        lda MusBeat
        cmp #STEPS-1
        bcs MS_Play             ; over: the last note dies away
        inc MusBeat
MS_Step:
        ldy MusBeat
        lda Run3,y
        bpl MS_Calm
        sta StrikeNow
MS_Calm:
        and #$7F
        cmp #62
        beq MS_Left
        ldx #0
        stx ArpAge
        cmp #63
        bne MS_Note
        dec ArpAge              ; 255 is silence
        bne MS_Left             ; always
MS_Note:
        cmp #64
        bcc MS_One
        and #$3F
        sta ArpCh               ; three notes a chord
        asl
        adc ArpCh
        sta ArpCh
        inx
MS_One: stx RollOn
        sta ArpNote
        ldx #0                  ; from bar 9 on every other note is the same
        cpy #8*16               ; G#, over and over: keep it in the background
        bcc MS_Full
        tya
        lsr
        bcc MS_Full
        ldx #32
MS_Full:
        lda RollOn              ; chords swell instead of being struck
        beq MS_Env
        ldx #64
MS_Env: stx ArpSoft
MS_Left:
        tya
        lsr
        bcs MS_Play
        tay
        lda Left3,y
        cmp #254
        beq MS_Play
        sta BassNote
        ldx #0
        stx BassAge
        ldx #1                  ; long if the next one is a hold
        lda Left3+1,y
        cmp #254
        beq MS_Long
        dex
MS_Long:
        stx BassLong

MS_Play:
        ldx ArpNote
        lda RollOn
        beq MS_Sing
        lda ArpAge              ; four frames each, then the top note stays
        lsr
        lsr
        cmp #3
        bcc MS_Roll
        lda #2
MS_Roll:
        clc
        adc ArpCh
        tay
        ldx Rolls,y
MS_Sing:
        lda NoteF,x
        sta AUDF2
        lda ArpAge
        lsr
        cmp #32
        bcc MS_A
        lda #31
MS_A:   clc
        adc ArpSoft
        tay
        lda EnvRun,y
        ora #$A0
        sta AUDC2
        ldx BassNote
        lda BassLo,x
        sta AUDF3
        lda BassHi,x
        sta AUDF4
        lda BassAge
        lsr
        ldx BassLong
        beq MS_Shrt
        lsr
        tay
        lda EnvLong,y
        jmp MS_B
MS_Shrt:
        cmp #32
        bcc MS_S
        lda #31
MS_S:   tay
        lda EnvLeft,y
MS_B:   ora #$A0
        sta AUDC4
        jmp MP_Age

; Stored backwards and interleaved, for the loop above: MelPtr hi, lo,
; BassPtr hi, lo, ArpPtr hi, lo.
TuneTab:
        .byte >Mel1,>Mel2,>Mel4,>Mel5,>Mel6,<Mel1,<Mel2,<Mel4,<Mel5,<Mel6
        .byte >Bass1,>Bass2,>Bass4,>Bass5,>Bass6,<Bass1,<Bass2,<Bass4,<Bass5,<Bass6
        .byte >Arp1,>Arp2,>Arp4,>Arp5,>Arp6,<Arp1,<Arp2,<Arp4,<Arp5,<Arp6
TickLen: .byte 4,4,4,4,5,5         ; frames, by tune; the storm has its own
ArpGrid:
        .byte 0,$FF,$FF,$FF,1,$FF,$FF,$FF,2,$FF,$FF,$FF,0,0,0,0
        .byte 0,$FF,$FF,1,$FF,$FF,2,$FF,$FF,3,$FF,$FF
