; ====================================================================
; memmap.inc - where everything lives.
; ====================================================================
; atasm says nothing when a .ds region lands on something else: it emits
; no bytes, so there is nothing to warn about.  tools/check_layout.py is
; what catches that; add new regions to its table.

LOWBASE      = $0700            ; ...$1FFF: where a DOS lives while it loads us.
                                ; So this part is loaded at LOWLOAD (see
                                ; tools/pack.py) and Start moves it down
LOWLOAD      = $7400            ; = DISTXB, not built yet
CODEBASE     = $2000            ; ...$3BFF
SHADEHIB     = $3C00            ; four pages built by BuildShade: the water's
SHADELOB     = $3D00            ; brightness, so fading it is a rebuild of
SHADEHI1B    = $3E00            ; these and costs the pixel loop nothing
SHADELO1B    = $3F00
CONSTB       = $4000            ; small constant tables, to $41FF
SIN512B      = $4200            ; waves at full height, 2 pages
DROPTABB     = $4400            ; 8 x 512, the drop's ring by strength
SRCBASE      = $5400            ; run-time tables first, then dist_by_dy,
                                ; which only BuildDistX reads
SkatePix     = $5700            ; 5 pages: the skater.  Loaded at WATERBASE and
                                ; put here once dist_by_dy is used up
RiseGl       = $5C00            ; the same for the rising Fuji, and what it
RiseMk       = RiseGl+448       ; leaves of the hills.  Loaded at
StarX        = RiseMk+448       ; and the constellation
StarY        = StarX+STARS
RISELOAD     = DROPTABB         ; and moved before DropTabs is built
RiseGo       = $7000            ; the Fuji in gold and the fish, once DropWave is
FishPix      = RiseGo+448       ; used up.  Loaded where the players will be
FishArc      = FishPix+120
Sun0         = FishArc+48
Sun1         = Sun0+LOGO_H
Sun2         = Sun1+LOGO_H
Sun3         = Sun2+LOGO_H
BirdKeep     = $5400            ; free then as well
BirdBuf      = $5480
WAVEB        = $6000            ; 8 x 512, the waves by height.  Built LAST,
                                ; over dist_by_dy and DropWave, both used up
DROPWAVEB    = $6C00
DISTXB       = $7400            ; 32 x 256
FONTSKY      = $9400            ; stars, hills, raindrops
DLBASE       = $9800            ; must not cross 1K
SKYBASE      = $9940            ; 9 rows of 40
PMBASEA      = $9800            ; 2K aligned; players start at +$300, so the
                                ; two regions above fit in the unused part
WATERBASE    = $A000            ; 32 rows of 40; no row crosses 4K.  A tune after it
GOLDLOAD     = PMBASEA+$300
IDXBASE      = $A600            ; and the variables after it
FONTCLOUD    = $AC00
CLOUDMAPB    = $B000            ; 4 pages, one per row
; stage.asm: 2K that belong to the skater, the rising Fuji and the constellation or to the
; storm's clouds, and both under the OS
STAGEB       = $5800
UNDERSTORM   = $C000
UNDERDAY     = $C800
STORMLOAD    = $4800            ; behind RISELOAD, in what becomes DropTabs
ONCEBASE     = $5000            ; and behind that once.asm
STAGECODE    = Sun3+LOGO_H      ; loaded behind GOLDLOAD and moved with it
STAGEINIT    = GOLDLOAD+$400
FOGCODE      = $5640            ; free once dist_by_dy is used up
FOGVARS      = $56C0
FOGLOAD      = PMBASEA+$780     ; pack.py knows these two loads as well
ARTBASE      = $B400            ; sprites, palettes, curves
