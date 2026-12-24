; ====================================================================
; boot.asm - start-up, the main loop, the vertical blank
; ====================================================================
; The vertical blank runs the show and settles everything the display list
; interrupts will read.  The main loop computes water as fast as it can
; and never touches anything the beam is using.
; ====================================================================

        *= CODEBASE
Start:
        lda #0                  ; screen off while the tables are built
        sta SDMCTL
        sta DMACTL
        ldx #>[LowEnd-LOWBASE+255]      ; the low part to its place
        ldy #0
ST_Cp:  lda LOWLOAD,y
        sta LOWBASE,y
        iny
        bne ST_Cp
        inc ST_Cp+2
        inc ST_Cp+5
        dex
        bne ST_Cp
        lda #>STORMLOAD
        ldx #>UNDERSTORM
        jsr ToUnder
        jsr BuildFoldTabs
        jsr BuildDyTabs
        jsr BuildDistX
        ldx #4                  ; used up what was there: the Fuji's pictures
        ldy #0
ST_Ri:  lda RISELOAD,y
        sta RiseGl,y
        iny
        bne ST_Ri
        inc ST_Ri+2
        inc ST_Ri+5
        dex
        bne ST_Ri
        jsr InitSin512
        jsr BuildBanks
        jsr BuildDropTabs
        jsr BuildWaves          ; LAST: it reuses the memory of the sources
        jsr SkateIn
        ldx #4                  ; and the gold
        ldy #0
ST_Go:  lda GOLDLOAD,y
        sta RiseGo,y
        iny
        bne ST_Go
        inc ST_Go+2
        inc ST_Go+5
        dex
        bne ST_Go
        jsr StageInit
        jsr BuildDList
        jsr InitSky
        jsr FixHues
        jsr PMInit
        jsr ClearRain
        jsr SoundInit
        jsr DirInit

        ldx #R2PAccHi-SlowTime  ; the waves start out of step
MI_L:   lda WaveSeed,x
        sta SlowTime,x
        dex
        bpl MI_L
        lda #0
        sta FrameCnt
        sta RipOn
        sta FlashCnt
        sta ThunderDly
        sta RumbleCnt
        sta BoltLit
        sta Parity
        sta WobPh
        sta RainPh
        sta CloudCnt
        sta GlintY
        sta StrikeNow
        sta MusOn
        sta BirdP
        sta StarSt
        sta StarAt
        sta BirdGo
        jsr SkyInit
        jsr LifeInit
        jsr WinterInit
        lda #$5A
        sta RandSeed
        lda #10
        sta SpawnCnt
        sta StormTimer
        sta TickCt
        jsr Director            ; the opening scene's settings
        lda PCur+P_DIM
        jsr BuildShade
        jsr RenderWater         ; both halves of the first picture
        jsr RenderWater

        sei
        lda #0
        sta NMIEN
        lda #<DList
        sta SDLSTL
        lda #>DList
        sta SDLSTL+1
        lda #>CloudFont
        sta CHBAS
        lda #$14                ; missiles are a fifth player; playfield in
        sta GPRIOR              ; front of players, so hills and clouds hide
                                ; what is behind them
        lda #<DLI_Top
        sta VDSLST
        lda #>DLI_Top
        sta VDSLST+1
        ldx #>VBI
        ldy #<VBI
        lda #7
        jsr SETVBV
        lda #$3E                ; normal width, one-line players, missiles
        sta SDMCTL
        lda #$C0
        sta NMIEN
        cli

Main:
        jsr ReadKeys
        jsr DawnScene
        jsr FogLift
        jsr WinterScene
        jsr UpdateStorm
        jsr UpdateRain
        jsr ServeSplash
        jsr FadeShade
        jsr RenderWater
        jsr PlotOverWater
        inc FrameCnt
        jmp Main

WaveSeed:                       ; SlowTime ... R2PAccHi, in that order
        .byte 0,0,0, 0,20, 0,52, 0,0, 0,96, 0,66, 0,170

; --------------------------------------------------------------------
; Vertical blank.  First whatever the top of the screen needs, then the
; sprites, whose rows come later: on an NTSC machine there is less time.
; --------------------------------------------------------------------
VBI:
        lda #0
        sta ATRACT
        sta DliIdx
        sta SIZEM
        lda #<DLI_Top
        sta VDSLST
        lda #>DLI_Top
        sta VDSLST+1
        lda InVbi               ; still busy with the last frame?  Then let it
        beq VB_Go               ; finish: this one keeps the old picture
        inc Missed
        jmp XITVBV
VB_Go:  inc InVbi
        lda DawnAt              ; no storm by day, and no time to spare
        bne VB_Day
        jsr StageTick
VB_Day:
        jsr Director
        dec TickCt
        bne VB_NoT
        lda #TICK
        sta TickCt
        jsr StormTick
        jsr SoundUpdate
VB_NoT: jsr MusicTick
        jsr StormFrame
        lda DawnAt
        bne VB_Day2
        jsr GreyTick
VB_Day2:
        jsr SkyFade
        jsr SkyColours
        jsr CloudScroll
        jsr SpriteRegs
        jsr RainStrips
        jsr DrawMoon
        jsr DrawLogo
        jsr Glints
        jsr LifeTick
        jsr StrikeTick
        jsr StarTick
        jsr DawnTick
        jsr WinterTick
        jsr ShadeStep
        jsr BirdTick
        inc WobPh
        dec RainPh
        dec InVbi
        jmp XITVBV

; --------------------------------------------------------------------
; 0-5 sets the weather, A gives it back to the script, SPACE strikes.
; --------------------------------------------------------------------
ReadKeys:
        lda CH
        cmp #$FF
        beq RK_Ret
        ldx #$FF
        stx CH
        and #$3F
        cmp #$21
        bne RK_A
        sta StrikeNow
        rts
RK_A:   cmp #$3F
        bne RK_Dig
        lda #0
        sta ManRain
        rts
RK_Dig: ldx #RAIN_MAX
RK_L:   cmp DigitKey,x
        beq RK_Set
        dex
        bpl RK_L
RK_Ret: rts
RK_Set: lda BirdP               ; the birds or the mist have the drops' glyphs
        ora FogLf
        bne RK_Ret
        stx PCur+P_RAIN
        stx PTgt+P_RAIN
        lda #1
        sta ManRain
        sta SpawnCnt
        rts
DigitKey:
        .byte $32,$1F,$1E,$1A,$18,$1D
