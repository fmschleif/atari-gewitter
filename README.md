# GEWITTER

A night on the lake, the morning after, and winter: a demo for the Atari XL/XE
(64K, PAL or NTSC), in 6502 assembler. It runs for nearly six minutes, then starts again.

`gewitter.xex` is ready to run: load it in an emulator or from any DOS or loader that
runs binary files. If you see garbage, there is a cartridge in the slot: the demo needs
the RAM underneath.

**Keys:** `0`-`5` set the rain by hand, `A` hands it back to the script, `SPACE` calls
down a bolt.

## Building

```sh
make            # build/gewitter.xex
make run        # start it in atari800
make test       # memory layout, and the whole show in a 6502 interpreter
```

Needs `atasm` and `python3`; `make art` also needs numpy. The show is one table at the
top of `src/director.asm`.

Music: Beethoven (Moonlight Sonata, Pastoral Symphony) and Vivaldi (Winter), arranged for
POKEY. `src/atari.inc` is by Freddy Offenga, Christian Groessler and Christian Krueger.

## License

MIT, see `LICENSE`. This does not cover `src/atari.inc`, which belongs to its authors.
