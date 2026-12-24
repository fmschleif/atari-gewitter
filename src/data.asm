; ====================================================================
; data.asm - every remaining *=, and the guards.  Include LAST.
; ====================================================================
        *= CONSTB
DistRowLoTab:
    I .= 0
    .REPT 32
        .BYTE (DistByDy_0+I*164)&LO
        I .= I+1
    .ENDR
DistRowHiTab:
    I .= 0
    .REPT 32
        .BYTE (DistByDy_0+I*164)/HI
        I .= I+1
    .ENDR
ScrLoTab:
    I .= 0
    .REPT WATER_H
        .BYTE (WaterBuf+I*WATER_WBYTES)&LO
        I .= I+1
    .ENDR
ScrHiTab:
    I .= 0
    .REPT WATER_H
        .BYTE (WaterBuf+I*WATER_WBYTES)/HI
        I .= I+1
    .ENDR
SkyLoTab:
    I .= 0
    .REPT SKY_ROWS
        .BYTE (SkyBuf+I*40)&LO
        I .= I+1
    .ENDR
SkyHiTab:
    I .= 0
    .REPT SKY_ROWS
        .BYTE (SkyBuf+I*40)/HI
        I .= I+1
    .ENDR
VyDistTab:
    .BYTE 0,4,8,12,16,20,24,28,32,36,40,44,48,52,56,60
    .BYTE 64,68,72,76,80,84,88,92,96,100,104,108,112,116,120,124
; Backwards: out of the water from 4, into it from 12.  Volume 0 ends it.  Soft and
; short: there is music, and it has to do without its second voice meanwhile.
FishF:  .byte 18,18,16,14, 60,60,54,48,42,36,30,26
FishC:  .byte $80,$81,$82,$81, $80,$81,$81,$81,$82,$82,$82,$81
FlashPalLo: .byte <FlashFull,<FlashFade,<FlashSheet
FlashPalHi: .byte >FlashFull,>FlashFade,>FlashSheet
; 14 backgrounds from the top row down (dark behind the clouds, which GTIA ORs them into), then the six of SkyPal.  The hills stay black: that is the silhouette.
FlashFull:
        .byte $80,$80,$82,$84,$88,$88,$88,$8A,$8A,$8A,$8C,$8C,$8C,$8C
        .byte $06,$0E,$0A, $00,$0E,$0E
FlashFade:
        .byte $80,$80,$80,$82,$82,$84,$84,$84,$84,$86,$86,$86,$88,$88
        .byte $02,$0A,$06, $00,$0C,$08
FlashSheet:
        .byte $80,$80,$80,$82,$82,$82,$80,$80,$80,$80,$82,$82,$82,$82
        .byte $04,$0E,$08, $00,$0A,$82
        .INCLUDE "art/winter.asm"
        .INCLUDE "art/birds.asm"
        .INCLUDE "art/music6.asm"
        .if * > SIN512B
        .error "the constants run into the waves"
        .endif

        *= SHADEHIB
ShadeHi:  .ds 256
        *= SHADELOB
ShadeLo:  .ds 256
        *= SHADEHI1B
ShadeHi1: .ds 256
        *= SHADELO1B
ShadeLo1: .ds 256
        *= SIN512B
SinScaled512: .ds 512
        *= DROPTABB
DropTabs: .ds 8*512
        *= RISELOAD             ; only until Start has moved it
        .INCLUDE "art/rise.asm"
        .INCLUDE "art/stars.asm"    ; right behind it
        *= STORMLOAD            ; only until Start has put it under the OS
        .INCLUDE "art/storm.asm"

        *= SRCBASE
        .INCLUDE "tables/sinscaled.asm"
        .INCLUDE "tables/base_soft.asm"
        .INCLUDE "tables/vyphase.asm"
        .INCLUDE "tables/vshift.asm"
SrcKeep:                        ; below here is needed at run time
        .INCLUDE "tables/dist_by_dy_round.asm"
        *= DROPWAVEB
        .INCLUDE "tables/droptab.asm"
        *= WAVEB
WaveTabs: .ds 8*512
        .if SrcKeep > SkatePix
        .error "the skater overwrites a table that is still in use"
        .endif
        .if SrcKeep > WAVEB
        .error "the wave tables overwrite a table that is still in use"
        .endif
        *= DISTXB
DistX:  .ds 32*256

        *= FONTSKY
        .INCLUDE "art/skyfont.asm"
        *= DLBASE
DList:  .ds 3+CLOUD_ROWS*3+3+SKY_ROWS-1+WATER_SCAN*3+3
DListEnd:
        *= SKYBASE
SkyBuf: .ds SKY_ROWS*40
SkyBufEnd:
        *= PMBASEA
PMArea:
        *= PMBASEA+$300
Missiles: .ds 256
Player0:  .ds 256
Player1:  .ds 256
Player2:  .ds 256
Player3:  .ds 256
        .if DListEnd > SKYBASE
        .error "display list runs into SkyBuf"
        .endif
        .if SkyBufEnd > Missiles
        .error "SkyBuf runs into the missiles"
        .endif

        *= GOLDLOAD             ; only until Start has moved it
        .INCLUDE "art/gold.asm"
        *= WATERBASE
WaterBuf: .ds WATER_H*WATER_WBYTES
        *= WATERBASE            ; only until SkateIn has moved it
        .INCLUDE "art/skater.asm"
        *= WATERBASE+WATER_H*WATER_WBYTES
        .INCLUDE "art/music5.asm"  ; exactly the page between here and the variables

        *= IDXBASE
FoldE:      .ds 80
FoldO:      .ds 80
Dy0Page:    .ds WATER_H
Dy1Page:    .ds WATER_H
SatVal:     .ds 4
CellNo:     .ds 1
CellLum:    .ds 1
CellVal:    .ds 1
; rain
FallAct:    .ds FALL_MAX
FallX:      .ds FALL_MAX
FallRowT:   .ds FALL_MAX
FallPosLo:  .ds FALL_MAX
FallPosHi:  .ds FALL_MAX
FallVelLo:  .ds FALL_MAX
FallVelHi:  .ds FALL_MAX
FallCell:   .ds FALL_MAX
FallCol:    .ds FALL_MAX
FallOn:     .ds FALL_MAX
SplAct:     .ds SPL_MAX
SplX:       .ds SPL_MAX
SplRow:     .ds SPL_MAX
StripAt:    .ds STRIPS
StripsUp:   .ds 1
; storm
FlashSeq:   .ds 8
StrikeLv:   .ds 1
StrikeNow:  .ds 1
Flash:      .ds 1
Bolt0:      .ds BOLT_N
Bolt1:      .ds BOLT_N
Bolt2:      .ds BOLT_N
Bolt3:      .ds BOLT_N
; director
PCur:       .ds NPARAM
PTgt:       .ds NPARAM
PRate:      .ds NPARAM
PCnt:       .ds NPARAM
ScrP:       .ds 2
DirSub:     .ds 1
DirTime:    .ds 1
ManRain:    .ds 1
; music
MusOn:      .ds 1
MusFrm:     .ds 1
MusUnit:    .ds 1
MusBeat:    .ds 1
MelPos:     .ds 1
MelLeft:    .ds 1
ArpCh:      .ds 1
ArpNote:    .ds 1
MelNote:    .ds 1
BassNote:   .ds 1
ArpAge:     .ds 1               ; the ages in this order
MelAge:     .ds 1
BassAge:    .ds 1
EchoAge:    .ds 1
EchoNote:   .ds 1
EchoSoft:   .ds 1
ArpSoft:    .ds 1
MelOn:      .ds 1
RollOn:     .ds 1
BassLong:   .ds 1
; picture
SkyTab:     .ds 14              ; these two are one block, copied together
SkyCols:    .ds 6
SKY_LINES    = 16+SKY_SCAN+16
LineCol:    .ds SKY_LINES       ; the sky without lightning
LineLev:    .ds SKY_LINES       ; which of its six shades each line has
LevCol:     .ds 6               ; and those shades
LevAt:      .ds 1
LevCnt:     .ds 1
RowLen:     .ds ALL_ROWS        ; scanlines with a colour of their own
ColNow:     .ds 6
ColAcc:     .ds 1
ColAt:      .ds 1
SkyWas:     .ds 1
SkyRate:    .ds 1
EdgeAt:     .ds 5
EdgeTo:     .ds 5
EdgeDst:    .ds 5
EdgeAcc:    .ds 5
EdgeA:      .ds 1
EdgeUp:     .ds 1
EdgeX:      .ds 1
EdgeRow:    .ds 1
DithOff:    .ds 1
TopNext:    .ds 1
MoonNow:    .ds 1
MoonCnt:    .ds 1
LogoTab:    .ds SKY_ROWS
LowHP:      .ds 4
RimRow:     .ds SKY_ROWS
MoonAt:     .ds 1
LogoAt:     .ds 1
GlintY:     .ds 1
CloudLo:    .ds 1
CloudHi:    .ds 1
CloudCnt:   .ds 1
ShadeAt:    .ds 1
ArpStep:    .ds 1
; winter
IceL:       .ds WATER_H         ; each row of the lake is open from here
IceR:       .ds WATER_H         ; to here
FlkY:       .ds FLAKES
CrkX:       .ds CRACKS
CrkY:       .ds CRACKS
; requests from the vertical blank for a splash
SpReq:      .ds 1               ; 1 a splash, 2 with a ring
SpX:        .ds 1
SpRow:      .ds 1
; life on the lake
WinCol:     .ds 1
LifeCnt:    .ds 1
ShotT:      .ds 1
FishT:      .ds 1               ; the fish: its age,
FishN:      .ds 1               ; which of two places,
FishTop:    .ds 1
FishSn:     .ds 1               ; its sound
FishX:      .ds 1
FishGap:    .ds 1
WatSz:      .ds 1
; the strike
HitT:       .ds 1
HitBolt:    .ds 1
BoltMin:    .ds 1
BoltMax:    .ds 1
GrAct:      .ds GRAINS
GrX:        .ds GRAINS
GrYLo:      .ds GRAINS
GrYHi:      .ds GRAINS
GrVLo:      .ds GRAINS
GrVHi:      .ds GRAINS
; dawn
DawnAt:     .ds 1
RiseTop:    .ds 1               ; line of the 56 where it begins, as drawn
RiseCol:    .ds 1               ; columns left to redraw
Wet:        .ds 1
DripAt:     .ds 1
DripC:      .ds 6
DripY:      .ds 6
DripP:      .ds 6
HueLine:    .ds 28              ; the water's hue, per two scanlines
HueAt:      .ds 1               ; whose turn it is
MirFrom:    .ds 1
DawnEnd:    .ds 1
InVbi:      .ds 1
Missed:     .ds 1               ; frames the vertical blank had to skip, for the tests
GoldY:      .ds 1               ; lines drawn in gold
ShineQ:     .ds 1               ; the gleam: where it is,
ShineI:     .ds 1               ; which of its columns is next,
ShineP:     .ds 1               ; and the pause until the next one
; winter
Winter:     .ds 1
PlMode:     .ds 1               ; the players are 0 as ever, 1 flakes
SnowUp:     .ds 1
IceAt:      .ds 1
CrkN:       .ds 1
FlkOn:      .ds FLAKES
FlkX:       .ds 4
FlkAcc:     .ds 4
FlkMv:      .ds 4
SkSeg:      .ds 1               ; the skater: 0, or which line of SkTab + 4,
SkT:        .ds 1               ; frames left of it,
SkLo:       .ds 2               ; and where she is, across and down
SkHi:       .ds 2
TrkX:       .ds 1
MetE:       .ds 2               ; two shooting stars: entry, last entry,
MetL:       .ds 2
MetX:       .ds 2               ; place, step
MetD:       .ds 2
DiaT:       .ds 4               ; four diamonds: age, entry, place
DiaE:       .ds 4
DiaX:       .ds 4
Gilt:       .ds 1               ; 1 gold, more: it goes, 128 gone
GildEnd:
StarSt:     .ds 1               ; the constellation
StarAt:     .ds 1
StarCol:    .ds 9               ; its colour in each row
BirdP:      .ds 1               ; where the birds are,
BirdGo:     .ds 1               ; and how many steps are due
VarsEnd:
        .if VarsEnd > FONTCLOUD
        .error "variables run into the cloud font"
        .endif

        *= FONTCLOUD
        .INCLUDE "art/cloudfont.asm"
        *= CLOUDMAPB
        .INCLUDE "art/cloudmap.asm"
        *= ARTBASE
        .INCLUDE "art/sprites.asm"
        .INCLUDE "art/skypal.asm"
        .INCLUDE "art/glass.asm"

        .INCLUDE "art/skymap.asm"
        .INCLUDE "art/music.asm"
        .INCLUDE "skatetab.asm"
ArtEnd:

        .INCLUDE "stage.asm"
        .INCLUDE "once.asm"
        *= $02E0
        .word Start
        .if LowEnd > CODEBASE
        .error "the low part runs into the code"
        .endif
