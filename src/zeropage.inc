; ====================================================================
; zeropage.inc
; ====================================================================
        *= $80
; --- water ---
SlowTime        .ds 1
PhaseAccLo      .ds 1
PhaseAccHi      .ds 1
R0XAccLo        .ds 1
R0XAccHi        .ds 1
R1XAccLo        .ds 1
R1XAccHi        .ds 1
R0PAccLo        .ds 1
R0PAccHi        .ds 1
R1PAccLo        .ds 1
R1PAccHi        .ds 1
R2XAccLo        .ds 1
R2XAccHi        .ds 1
R2PAccLo        .ds 1
R2PAccHi        .ds 1
RowY            .ds 1
VyVal           .ds 1
VyPhase         .ds 1
OffE            .ds 1
OffO            .ds 1
PhaseBase1      .ds 1
PackHiNib       .ds 1
SrcCy           .ds 1           ; the third source: wave 2 or the drop
Src2Wave        .ds 1
Off2E           .ds 1
Off2O           .ds 1
Parity          .ds 1
; --- scratch, main loop only: the vertical blank has its own ---
TmpM            .ds 1
TmpH            .ds 1
TmpX            .ds 1
TmpLo           .ds 1
TmpHi           .ds 1
SrcPtr          .ds 2
DLPtr           .ds 2
DyCnt           .ds 1
RepCnt          .ds 1
StampI          .ds 1
StampN          .ds 1
; --- rain and storm ---
FrameCnt        .ds 1           ; passes of the main loop
SpawnCnt        .ds 1
RipOn           .ds 1
RipRow          .ds 1
RipCy           .ds 1
RipPhLo         .ds 1
RipPhHi         .ds 1
RipAmp          .ds 1
RipOffE         .ds 1
RipOffO         .ds 1
RandSeed        .ds 1
SndSeed         .ds 1
FlashCnt        .ds 1
ThunderDly      .ds 1
RumbleCnt       .ds 1
StormTimer      .ds 1
StrikeKind      .ds 1           ; 0 = sheet lightning
BoltX           .ds 1
BoltDir         .ds 1
; --- sound ---
Ch2Vol          .ds 1
Ch2Frq          .ds 1
Ch3Vol          .ds 1
TickCnt         .ds 1
; --- vertical blank and display list interrupts ---
VTmp            .ds 1
VTmp2           .ds 1
VPtr            .ds 2
DliIdx          .ds 1
BoltLit         .ds 1
Kernel          .ds 1           ; the sky's busy loop runs this frame
RainMask        .ds 1           ; $FF while the Fuji shows the rainbow
KernCol         .ds 1
HueOfs          .ds 1           ; $10 on NTSC machines, see FixHues
RainPh          .ds 1
WatHue          .ds 1
GlintCol        .ds 1
GlassCol        .ds 1
GlassSz         .ds 1
GlassBase       .ds 1
GlassLen        .ds 1
GC              .ds 1
GL              .ds 1
GR              .ds 1
WobPh           .ds 1
WatVec          .ds 2           ; what the interrupt inside the water runs
TickCt          .ds 1
MusPtr
ArpPtr          .ds 2           ; these three in this order
BassPtr         .ds 2
MelPtr          .ds 2
GlintX          .ds 2           ; where players 0 and 1 are in the water,
WatHP           .ds 2           ; 2 and 3,
WatCol          .ds 2           ; and the colours of those
; the rising Fuji, one column of it
PBg             .ds 2
PMk             .ds 2
PGl             .ds 2
PDst            .ds 2
PGo             .ds 2
