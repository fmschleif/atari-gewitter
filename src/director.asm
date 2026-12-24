; ====================================================================
; director.asm - the script of the show, and the machine that plays it
; ====================================================================
; Every parameter has a value, a target and a rate.  The script only sets
; targets; each frame Ramp walks every value one step nearer, once per
; `rate` frames.  Rate 0 jumps.  Nothing else in the program knows what
; time it is, so this table is the whole choreography.
; ====================================================================

; Time is in units of 32 frames, 0.64 s on a PAL machine, from the start of
; the chapter.
;              time  parameter  target    frames/step
Script:
; --- silence: black water, single drops -------------------------------
        .byte    0,  P_SKY,    SKY_BLACK,          0
        .byte    0,  P_DIM,    44,         0
        .byte    0,  P_AMP,    0,          0
        .byte    0,  P_RAIN,   1,          0
        .byte    0,  P_MOON,   HIDDEN,     0
        .byte    0,  P_LOGO,   HIDDEN,     0
        .byte    0,  P_LCOL,   0,          0
        .byte    0,  P_STORM,  0,          0
        .byte    0,  P_GLASS,  0,          0
        .byte    0,  P_CLOUD,  9,          0
        .byte    0,  P_MUSIC,  0,          0
        .byte    0,  P_WIN,    0,          0
        .byte    0,  P_DAWN,   0,          0
        .byte    0,  P_RISE,   0,          0
        .byte    0,  P_WARM,   0,          0
        .byte    0,  P_GOLD,   0,          0
        .byte    0,  P_SNOW,   0,          0
        .byte    0,  P_ICE,    0,          0
        .byte    0,  P_FROST,  0,          0
        .byte    0,  P_CRACK,  0,          0
        .byte    0,  P_SKATE,  0,          0
        .byte    0,  P_BIRD,   0,          0
        .byte    0,  P_STAR,   0,          0
        .byte    0,  P_METEOR, 0,          0
        .byte    0,  P_GILD,   0,          0
        .byte    0,  P_MIST,   0,          0
        .byte    0,  P_GREY,   0,          0
        .byte    6,  P_WIN,    1,          0        ; somebody is awake
; --- a moonlit night --------------------------------------------------
        .byte   13,  P_SKY,    SKY_MOON,          120
        .byte   13,  P_DIM,    24,         30
        .byte   13,  P_AMP,    4,          120
; The music starts, and a bar of it is 6 units: 18, 24, 30, 36; the tune
; comes in at 47 with the Fuji in its place; bar 9 ends at 72.
        .byte   18,  P_RAIN,   0,          0
        .byte   18,  P_MUSIC,  1,          0
        .byte   20,  P_MOON,   MOON_UP,    5
        .byte   33,  P_SHOT,   1,          0
; --- the Fuji rises behind the hills, and is mirrored -----------------
        .byte   38,  P_GHUE,   $30,        0
        .byte   38,  P_GLASS,  1,          0
        .byte   38,  P_LCOL,   7,          24
        .byte   38,  P_LOGO,   LOGO_UP,    4
        .byte   60,  P_SHOT,   1,          0
; --- clouds come in, the light goes -----------------------------------
        .byte   72,  P_CLOUD,  8,          0
        .byte   73,  P_MUSIC,  0,          0
        .byte   73,  P_RAIN,   1,          0
        .byte   74,  P_SKY,    SKY_STORM,          80
; The Fuji sinks behind the hills while it still glows, so that no black shape
; is left standing; in the storm it is back, at once and in all colours.
        .byte   76,  P_LOGO,   HIDDEN,     4
        .byte   78,  P_LCOL,   0,          30
        .byte   78,  P_GREY,   1,          0
        .byte   84,  P_GLASS,  0,          0
        .byte   84,  P_RAIN,   2,          0
        .byte   84,  P_STORM,  1,          0
        .byte   84,  P_GREY,   2,          0
        .byte   84,  P_AMP,    8,          90
        .byte   84,  P_DIM,    16,         30
; --- the storm --------------------------------------------------------
        .byte   96,  P_RAIN,   3,          0
        .byte   98,  P_STORM,  2,          0
        .byte  106,  P_RAIN,   4,          0
        .byte  116,  P_RAIN,   5,          0
; Presto agitato: 12 bars of 4 units, 126 to 174, the first eight of them the
; climax.  The lightning is in the score: see gen_music.py.
        .byte  126,  P_STORM,  3,          0
        .byte  126,  P_MUSIC,  3,          0
        .byte  126,  P_LOGO,   LOGO_UP,    0
; The hardest chord, bar 9 at 158: it hits the Fuji, which glows and falls to
; sparks.  The bolt is the score's, a sixteenth before the chord.
        .byte  157,  P_HIT,    1,          0
        .byte  159,  P_STORM,  2,          0
        .byte  160,  P_RAIN,   4,          0
; --- it passes --------------------------------------------------------
        .byte  164,  P_RAIN,   3,          0
        .byte  170,  P_STORM,  1,          0
        .byte  170,  P_GREY,   1,          0
        .byte  170,  P_AMP,    4,          90
        .byte  170,  P_DIM,    24,         22
        .byte  172,  P_RAIN,   2,          0
        .byte  174,  P_GREY,   0,          0
        .byte  174,  P_SKY,    SKY_MOON,          80
        .byte  178,  P_STORM,  0,          0
        .byte  180,  P_RAIN,   1,          0
        .byte  182,  P_MUSIC,  0,          0
; --- the big glass Fuji drifts across the water -----------------------
        .byte  182,  P_GHUE,   $50,        0
        .byte  182,  P_GX,     18,         0
        .byte  182,  P_GLASS,  2,          0
        .byte  182,  P_GX,     240,        4
        .byte  184,  P_MUSIC,  2,          0
        .byte  186,  P_WIN,    1,          0
        .byte  191,  P_SHOT,   1,          0
        .byte  199,  P_FISH,   4,          0
; --- and silence ------------------------------------------------------
        .byte  206,  P_SKY,    SKY_BLACK,          70
        .byte  206,  P_DIM,    44,         18
        .byte  206,  P_AMP,    0,          60
        .byte  206,  P_RAIN,   0,          0
        .byte  214,  P_GLASS,  0,          0
        .byte  217,  P_MUSIC,  0,          0
        .byte  219,  P_NEXT,   0,          0
; --- the second chapter: before the light ------------------------------
        .byte    0,  P_MOON,   HIDDEN,     0
        .byte    1,  P_DAWN,   1,          0
        .byte    1,  P_LCOL,   7,          0
        .byte    1,  P_CLOUD,  14,         0
        .byte    2,  P_SKY,    SKY_DAWN,   150
        .byte    3,  P_DIM,    10,         30
        .byte    3,  P_AMP,    3,          120
; A bar of the song is 3 units: two of accompaniment, three times eight, two.
        .byte    5,  P_MUSIC,  4,          0
        .byte    6,  P_WARM,   65,         13
; Mist on the lake: the sun and the Fuji rise from it, and by day it dissolves.
        .byte    8,  P_MIST,   178,        2        ; 23 rows, FogBank has 24
        .byte   10,  P_LOGO,   SUN_UP,     11
        .byte   16,  P_WIN,    0,          0
; --- what the lake took it gives back ---------------------------------
        .byte   26,  P_RISE,   56,         10
        .byte   26,  P_AMP,    5,          40
        .byte   36,  P_MIST,   0,          2        ; gone by 52: the day's sky takes all the time there is
        .byte   44,  P_BIRD,   1,          0        ; before the sun at 56
        .byte   46,  P_AMP,    2,          90
; --- day: gold runs down the Fuji, the sun climbs, the lake turns blue --
        .byte   47,  P_GOLD,   56,         4
        .byte   52,  P_SKY,    SKY_DAY,    170
        .byte   52,  P_LOGO,   SUN_HIGH,   7
        .byte   53,  P_WARM,   0,          7
        .byte   66,  P_FISH,   6,          0
        .byte   78,  P_FISH,   2,          0        ; the last is gone by 88: the sunset needs the time
; --- evening: the sun sets in the first snow --------------------------
        .byte   85,  P_BIRD,   1,          0
        .byte   88,  P_SKY,    5,          60
        .byte   88,  P_WARM,   46,         9
        .byte   90,  P_LOGO,   HIDDEN,     5
        .byte   92,  P_MUSIC,  0,          0
        .byte   95,  P_SNOW,   1,          0
        .byte   99,  P_SNOW,   2,          0
        .byte   99,  P_LCOL,   3,          70
        .byte   99,  P_SKY,    SKY_BLACK,  70
        .byte  100,  P_WARM,   0,          6
        .byte  100,  P_DIM,    26,         16
        .byte  100,  P_AMP,    3,          60
        .byte  112,  P_NEXT,   0,          0
; --- the third chapter: winter -----------------------------------------
; A bar of the Largo is 240 frames, 7.5 units; 15 of them, 4 to 116.5.
        .byte    0,  P_SKY,    SKY_WINTER, 0
        .byte    0,  P_CLOUD,  7,          0
        .byte    1,  P_SKY,    SKY_SNOW,   100
        .byte    2,  P_WIN,    1,          0
        .byte    3,  P_LCOL,   7,          60
        .byte    4,  P_MUSIC,  5,          0
        .byte    4,  P_SNOW,   3,          0
; --- the lake freezes over, and gold turns to ice ----------------------
        .byte    9,  P_ICE,    40,         30
        .byte   34,  P_FROST,  10,         38
        .byte   49,  P_SNOW,   2,          0
        .byte   54,  P_SNOW,   1,          0
        .byte   59,  P_SNOW,   0,          0
; --- it clears up, and the northern sky begins to glow, and breathes ---
        .byte   64,  P_CLOUD,  12,         0
        .byte   66,  P_SKY,    SKY_GLOW,   250
        .byte   68,  P_SKATE,  1,          0        ; 48 units, see SkTab
        .byte   84,  P_SKY,    SKY_GLOW-1, 250
        .byte   94,  P_SKY,    SKY_GLOW,   250
        .byte  104,  P_SKY,    SKY_SNOW,   230
        .byte  119,  P_MUSIC,  0,          0
; --- the ice breaks: open water, and the first drops -------------------
        .byte  121,  P_CRACK,  1,          0
        .byte  123,  P_WIN,    0,          0
        .byte  124,  P_CRACK,  0,          0
        .byte  125,  P_CRACK,  1,          0
        .byte  126,  P_AMP,    4,          30
        .byte  127,  P_ICE,    0,          8
        .byte  128,  P_RISE,   0,          7
        .byte  130,  P_SKY,    SKY_WINTER, 70
        .byte  131,  P_LCOL,   0,          45
        .byte  131,  P_DIM,    50,         16
        .byte  137,  P_AMP,    0,          50
        .byte  144,  P_CRACK,  0,          0
        .byte  144,  P_SKY,    SKY_BLACK,  0
        .byte  144,  P_RISE,   0,          0
        .byte  144,  P_GOLD,   0,          0
        .byte  144,  P_FROST,  0,          0
        .byte  144,  P_DAWN,   0,          0
        .byte  146,  P_NEXT,   0,          0
; --- the end: a constellation.  A shooting star turns it to gold, and its
;     last star is the first drop -----------------------------------------
        .byte    1,  P_SKY,    SKY_BLACK+3, 90
        .byte    1,  P_DIM,    26,         13
        .byte    1,  P_AMP,    2,          90
        .byte    1,  P_WIN,    1,          0
        .byte    1,  P_GHUE,   $70,        0
        .byte    1,  P_RAIN,   1,          0
        .byte    5,  P_WIN,    0,          0        ; dark enough for stars
        .byte    6,  P_RAIN,   0,          0
        .byte    6,  P_GLASS,  1,          0
        .byte    6,  P_STAR,   STARS,      11
        .byte   10,  P_MUSIC,  6,          0
        .byte   11,  P_METEOR, 1,          0
        .byte   14,  P_SHOT,   1,          0
        .byte   17,  P_METEOR, 1,          0
        .byte   20,  P_METEOR, 2,          0        ; hits 26 frames later
        .byte   24,  P_METEOR, 1,          0
        .byte   26,  P_SHOT,   1,          0
        .byte   28,  P_METEOR, 1,          0
        .byte   30,  P_METEOR, 1,          0
        .byte   33,  P_METEOR, 1,          0
        .byte   35,  P_GILD,   0,          3
        .byte   42,  P_STAR,   1,          7
        .byte   42,  P_SKY,    SKY_BLACK,  80
        .byte   42,  P_DIM,    44,         14
        .byte   42,  P_AMP,    0,          90
        .byte   45,  P_MUSIC,  0,          0
        .byte   52,  P_STAR,   0,          1
        .byte   54,  P_GLASS,  0,          0
        .byte   57,  P_END,    0,          0

DirInit:
        ldx #NPARAM-1
DI_L:   lda #0
        sta PCur,x
        sta PTgt,x
        sta PRate,x
        lda #1
        sta PCnt,x
        dex
        bpl DI_L
        lda #SKY_BLACK
        sta PCur+P_SKY
        sta PTgt+P_SKY
        lda #HIDDEN
        sta PCur+P_MOON
        sta PTgt+P_MOON
        sta PCur+P_LOGO
        sta PTgt+P_LOGO
        sta MoonAt
        sta LogoAt
        lda #0
        sta ManRain
DirRestart:
        lda #0
        sta DirSub
        sta DirTime
        sta CloudLo
        sta CloudHi
        lda #<Script
        sta ScrP
        lda #>Script
        sta ScrP+1
        rts

; Once a frame, in the vertical blank.
Director:
        inc DirSub
        lda DirSub
        cmp #32
        bcc DR_Play
        lda #0
        sta DirSub
        inc DirTime
DR_Play:
        lda ScrP
        sta VPtr
        lda ScrP+1
        sta VPtr+1
        ldy #0
        lda DirTime
        cmp (VPtr),y
        bcc Ramp                ; not yet
        iny
        lda (VPtr),y
        cmp #P_NEXT
        bne DR_NoNx
        lda #0
        sta DirTime
        sta DirSub
        beq DR_Next             ; always
DR_NoNx:
        cmp #P_END
        bne DR_Do
        jsr DirRestart
        jmp Director
DR_Do:
        tax
        cpx #P_RAIN             ; somebody at the keyboard is making the
        bne DR_Set              ; weather: leave it to them
        lda ManRain
        bne DR_Next
DR_Set:
        iny
        lda (VPtr),y
        sta PTgt,x
        iny
        lda (VPtr),y
        sta PRate,x
        bne DR_Slow
        lda PTgt,x
        sta PCur,x
DR_Slow:
        lda #1
        sta PCnt,x
DR_Next:
        clc
        lda ScrP
        adc #4
        sta ScrP
        bcc DR_Play
        inc ScrP+1
        bcs DR_Play             ; always

Ramp:
        ldx #NPARAM-1
RM_L:   lda PCur,x
        cmp PTgt,x
        beq RM_N
        dec PCnt,x
        bne RM_N
        lda PRate,x
        sta PCnt,x
        lda PCur,x
        cmp PTgt,x
        bcc RM_Up
        dec PCur,x
        jmp RM_N
RM_Up:  inc PCur,x
RM_N:   dex
        bpl RM_L
        rts
