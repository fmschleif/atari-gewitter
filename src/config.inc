; ====================================================================
; config.inc - geometry and tuning.  Emits nothing.
; ====================================================================
SETVBV       = $E45C
HI           = $0100
LO           = $FF

; --- the picture: 104 lines of sky, 88 of water ----------------------
TOPLINE      = 32               ; first displayed scanline, and because the
                                ; players are at one-line resolution, also
                                ; the player byte it shows
CLOUD_ROWS   = 4                ; ANTIC 4, own character set, fine scrolled
SKY_ROWS     = 9                ; ANTIC 4, stars and hills
ALL_ROWS     = CLOUD_ROWS+SKY_ROWS
SPLIT_SCAN   = CLOUD_ROWS*8     ; where the clouds end...
SKY_SCAN     = ALL_ROWS*8       ; ...and the sky does
SPLIT_LINE   = TOPLINE+SPLIT_SCAN
HORIZON      = TOPLINE+SKY_SCAN
WATER_WBYTES = 40
WATER_H      = 32               ; rows computed
WATER_SCAN   = 88               ; scanlines shown, the sum of RowRep
SKYV0        = SPLIT_LINE/2     ; VCOUNT at the first line below the clouds
SKYV1        = HORIZON/2-3      ; where the busy loop lets go: early enough to
                                ; have the horizon's interrupt set up in time
BOLT_N       = HORIZON/2-SKYV0  ; path entries, one per two scanlines

; --- sprites ----------------------------------------------------------
MOON_H       = 30
MOON_X       = 150
MOON_UP      = TOPLINE+2        ; where it stops, clear of the split
LOGO_H       = 56
LOGO_X       = 88               ; left edge; it is 32 colour clocks wide
LOGO_UP      = SPLIT_LINE+3
HIDDEN       = HORIZON          ; a sprite here is entirely below the horizon
GLASS_N      = 30               ; must match gen_art.py
MIRROR_N     = 28
MIRROR_LINE  = 2                ; water lines the two glass kernels start on;
GLASS_LINE   = 16               ; at least 2, see DLI_Horizon

; --- the waves --------------------------------------------------------
INTERLACE    = 1                ; half the rows each pass
SPEED        = 4                ; per pass, and there are 12 to 15 a second
R0X_STEP     = -48*SPEED        ; the pattern drifts left
R1X_STEP     = -32*SPEED
R2X_STEP     = -40*SPEED
XFOLD        = 16
R0P_INC      = 4*SPEED
R1P_INC      = 3*SPEED
R2P_INC      = 5*SPEED
BASE_SHIFT   = 32               ; room for the third source's DC
DROP_DC      = 24
DROP_BIAS    = BASE_SHIFT-DROP_DC

; --- rain -------------------------------------------------------------
RAIN_MAX     = 5
RAIN_GLYPH   = 112              ; must match gen_art.py
STRIP_GLYPH  = 96               ; the background rain: STRIPS strips of three
STRIPS       = 4                ; glyphs, 24 scanlines each
STRIP_LEN    = 4                ; how long its streaks are
DROP_GRAV    = 80               ; 8.8 per pass
DROP_VEL0    = 768
DROP_PH_INC  = 2048             ; how fast a ring opens
DROP_PH_END  = 248              ; the phase goes 1, 9 ... 249: it must stop before it wraps
FALL_MAX     = 20
SPL_MAX      = 16
SPL_AGES     = 6
RIP_ROW_MIN  = 4                ; outside these the ring's distance wraps
RIP_ROW_MAX  = 28

; --- sound ------------------------------------------------------------
RUMBLE_FBASE = 90
RUMBLE_VMAX  = 10
HISS_DUCK    = 2
DROP_SLIDE   = 6
DROP_FMIN    = 8
DROP_FBASE   = 120
DROP_VOL0    = 12
DROP_DECAY   = 3

; --- storm ------------------------------------------------------------
FLASH_LEN    = 7                ; in ticks
TICK         = 3                ; frames; the beat of sound and lightning
BOLT_XMIN    = 54
BOLT_XMAX    = 200

; --- the director's parameters ---------------------------------------
P_SKY        = 0                ; see SKY_ below
P_DIM        = 1                ; water: 0 bright .. 60 black, in quarter shades
P_AMP        = 2                ; wave height 0..8
P_RAIN       = 3                ; 0..5
P_MOON       = 4                ; scanline of its top edge
P_LOGO       = 5                ; the same for the Fuji in the sky
P_LCOL       = 6                ; how brightly it is lit, 0..7
P_STORM      = 7                ; 0 none, 1 sheet, 2 bolts, 3 the climax
P_GLASS      = 8                ; 0 none, 1 reflection, 2 the big one
P_GX         = 9                ; where the big one is
P_CLOUD      = 10               ; frames per colour clock, 0 = still
P_GHUE       = 11               ; colour of the glass
P_MUSIC      = 12               ; 0 none, 1 moonlight, 2 its reprise, 3 storm,
                                ; 4 the shepherds' song, 5 winter, 6 the end
P_DAWN       = 13               ; 1: players are the sun, the Fuji is characters
P_RISE       = 14               ; scanlines of it out of the lake, 0..56
P_WARM       = 15               ; the water's hue, 0 blue .. 65 gold
P_WIN        = 16               ; a light in the window
                                ; 17 is free
P_SHOT       = 18               ; a shooting star;    these three are
P_FISH       = 19               ; so many fish leap;  set to 1 and do
P_HIT        = 20               ; lightning hits it;  their thing once
P_GOLD       = 21               ; scanlines of the risen Fuji that are gold, 0..56
P_SNOW       = 22               ; 0 none .. 3 thick
P_ICE        = 23               ; the lake: 0 open .. 40 frozen over
P_FROST      = 24               ; rows of the Fuji that are ice, 10 = all
P_CRACK      = 25               ; 1: the ice cracks
P_SKATE      = 26               ; 1: the skater comes, once
P_BIRD       = 27               ; 1: cranes pass, once
P_STAR       = 28               ; stars of the constellation that shine, 0..STARS
P_METEOR     = 29               ; 1: a shooting star, 2: the one that hits; once
P_GILD       = 30               ; how much of the Fuji it has turned to gold
P_MIST       = 31               ; mist on the lake: brightness at the horizon,
                                ; 0 none .. 240, more would overflow
P_GREY       = 32               ; storm clouds in 16 greys: 0 no, 1 get ready, 2 now
NPARAM       = 33
FOG_ROW      = 11               ; the mist's first character row
STARS        = 40               ; must match gen_art.py, like
STAR0_X      = 15               ; the place of the first of them
P_NEXT       = $FE              ; next chapter: time starts at 0 again
P_END        = $FF              ; start again

; steps of the sky, neighbours are neighbours: day .. dawn .. black .. night
SKY_DAY      = 0
SKY_DAWN     = 2
SKY_BLACK    = 8
SKY_MOON     = 13
SKY_STORM    = 17
SKY_WINTER   = 18               ; black as well: get here from SKY_BLACK in one step
SKY_SNOW     = 22
SKY_GLOW     = 24               ; and the northern sky glows

; --- dawn -------------------------------------------------------------
RISE_GLYPH   = 36               ; must match gen_art.py
RISE_H       = 56
RISE_ROW     = SKY_ROWS-7       ; row of the sky and column its cells start at
RISE_COL     = 16
SUN_X        = 48+RISE_COL*4    ; straight behind it
SUN_UP       = SPLIT_LINE+4
SUN_HIGH     = 14               ; half out at the top
FISH_H       = 24
GRAINS       = 16

; --- winter -----------------------------------------------------------
FLAKES       = 20               ; four players, five each
CRACKS       = 4
SKATE_H      = 26               ; the skater, and how many poses: as in gen_art.py
SKATE_N      = 12
