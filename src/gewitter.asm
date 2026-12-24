; ====================================================================
; GEWITTER - a night on the lake.  Atari XL/XE, 64K, atasm.
; ====================================================================
; The only file to assemble.  Include order is load order: boot.asm holds
; the *= for the code, data.asm every other one.
; ====================================================================
        .INCLUDE "atari.inc"        ; OS and hardware equates
        .INCLUDE "config.inc"       ; geometry and tuning
        .INCLUDE "memmap.inc"       ; where everything lives
        .INCLUDE "zeropage.inc"
        .INCLUDE "boot.asm"         ; start-up, main loop, vertical blank
        .INCLUDE "director.asm"     ; the script of the show
        .INCLUDE "display.asm"      ; display list and its interrupts
        .INCLUDE "rain.asm"         ; drops, splashes, the ripple
        .INCLUDE "storm.asm"        ; strikes and the bolts' paths
        .INCLUDE "sound.asm"        ; POKEY
        .INCLUDE "tables.asm"       ; built once at start-up
        .INCLUDE "render.asm"       ; the water
        .INCLUDE "life.asm"         ; window, fireflies, shooting star, fish
        .INCLUDE "winter.asm"       ; snow and ice
        .INCLUDE "lift.asm"         ; mist in front of the hills
        .INCLUDE "gild.asm"         ; which a shooting star turns to gold
; --- loaded elsewhere and moved down to $0700, see memmap.inc ---
        *= LOWBASE
        .INCLUDE "sky.asm"          ; colours and the cloud scroll
        .INCLUDE "sprites.asm"      ; moon, glints, the Fuji
        .INCLUDE "music.asm"        ; the player and its tunes
        .INCLUDE "strike.asm"       ; the Fuji is hit and falls to sparks
        .INCLUDE "dawn.asm"         ; the sun, and the Fuji out of the lake
        .INCLUDE "art/dawn.asm"
        .INCLUDE "flakes.asm"       ; winter's players
        .INCLUDE "skater.asm"
        .INCLUDE "overlay.asm"      ; what is drawn on top of the water
        .INCLUDE "birds.asm"
        .INCLUDE "stars.asm"        ; the constellation at the end
LowEnd:
        .INCLUDE "data.asm"         ; every other *=, and the guards
