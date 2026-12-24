/* xray - run the demo like shot.c, and write down who paints what.
 *
 *   xray prog.xex outdir frame,frame,... [ntsc]
 *
 * For each frame outdir/xNNNNN.bin:
 *   240 lines (scanline 8 to 247) of 32 + 192 + 384 bytes: the GTIA registers
 *       the line is drawn with (HSCROL in place of $1C, CHBASE of $1E), the players and missiles in it (a byte a colour
 *       clock, bits 0-3 players, 4-7 missiles), and its pixels as colours;
 *   64K of memory as it is on the way down, at scanline 232;
 *   4-byte records, one per write to a hardware register: scanline, cycle,
 *       register (GTIA $00-$1F, ANTIC $80-$8F), value.
 * And once palette.bin, the 256 colours as RGB.
 * tools/check_water.py looks for faults in that.
 *
 * The calls into GTIA and ANTIC are caught with the linker's --wrap, so the
 * emulator is the same unchanged library that shot.c uses.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libatari800.h"
extern int ANTIC_ypos, ANTIC_xpos, Colours_table[256];
extern UBYTE GTIA_pm_scanline[];
extern UBYTE MEMORY_mem[];
void __real_GTIA_NewPmScanline(void);
void __real_GTIA_PutByte(UWORD, UBYTE);
void __real_ANTIC_PutByte(UWORD, UBYTE);

static UBYTE reg[32], line[240][32 + 192], mem[65536], put[40000][4];
static int nput;

void __wrap_GTIA_NewPmScanline(void)
{
	int y = ANTIC_ypos - 8;
	__real_GTIA_NewPmScanline();
	if (y < 0 || y >= 240) return;
	memcpy(line[y], reg, 32);
	memcpy(line[y] + 32, GTIA_pm_scanline, 192);
	if (y == 224) memcpy(mem, MEMORY_mem, 65536);
}

static void note(int r, UBYTE v)
{
	static int last = 999;
	if (ANTIC_ypos < last) nput = 0;                /* a new frame */
	last = ANTIC_ypos;
	if (nput < 40000) { UBYTE *p = put[nput++]; p[0] = ANTIC_ypos > 255 ? 255 : ANTIC_ypos; p[1] = ANTIC_xpos; p[2] = r; p[3] = v; }
}

void __wrap_GTIA_PutByte(UWORD a, UBYTE v)
{
	if ((a & 31) != 0x1c && (a & 31) != 0x1e) reg[a & 31] = v;
	note(a & 31, v);
	__real_GTIA_PutByte(a, v);
}

long __wrap_time(long *t) { if (t) *t = 1; return 1; }   /* POKEY's dice: the same every run */

void __wrap_ANTIC_PutByte(UWORD a, UBYTE v)
{
	if ((a & 15) == 4) reg[0x1c] = v;
	if ((a & 15) == 9) reg[0x1e] = v;
	note(0x80 | (a & 15), v); 
	__real_ANTIC_PutByte(a, v);
}

int main(int argc, char **argv)
{
	char *av[] = { "atari800", "-config", "/dev/null", "-xl", "-pal", "-basic", "-xl-rev", "altirra",
	               "-sound", "-dsprate", "44100", "-audio16", NULL };      /* as in shot.c: the same frames */
	int want[512], n = 0, last = 0, f, i, y;
	input_template_t in;
	if (argc > 4 && !strcmp(argv[4], "ntsc")) av[4] = "-ntsc";
	if (argc < 4) { fprintf(stderr, "usage: xray prog.xex outdir frame,frame,...\n"); return 2; }
	for (char *v = strtok(argv[3], ","); v && n < 512; v = strtok(NULL, ",")) { want[n] = atoi(v); if (want[n] > last) last = want[n]; n++; }
	if (!libatari800_init(12, av) || !libatari800_reboot_with_file(argv[1])) { fprintf(stderr, "init failed\n"); return 1; }
	{
		char name[600]; snprintf(name, sizeof name, "%s/palette.bin", argv[2]);
		FILE *o = fopen(name, "wb"); if (!o) { perror(name); return 1; }
		for (i = 0; i < 256; i++) for (y = 16; y >= 0; y -= 8) fputc(Colours_table[i] >> y & 255, o);
		fclose(o);
	}
	for (f = 1; f <= last; f++) {
		libatari800_clear_input_array(&in);
		libatari800_next_frame(&in);
		for (i = 0; i < n && want[i] != f; i++) ;
		if (i == n) continue;
		char name[600]; snprintf(name, sizeof name, "%s/x%05d.bin", argv[2], f);
		FILE *o = fopen(name, "wb"); if (!o) { perror(name); return 1; }
		UBYTE *s = libatari800_get_screen_ptr();
		for (y = 0; y < 240; y++) { fwrite(line[y], 1, 224, o); fwrite(s + y * 384, 1, 384, o); }
		fwrite(mem, 1, 65536, o); fwrite(put, 4, nput, o);
		fclose(o);
	}
	return 0;
}
