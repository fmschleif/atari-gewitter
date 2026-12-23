/* shot - run a .xex in atari800's core with no window and save what it draws.
 *
 *   shot prog.xex frames [options]
 *     -o DIR            where frames go (frNNNNN.ppm)
 *     -s A,B,C          save these frames            -e N   save every Nth
 *     -k FRAME:CHAR     press a key at a frame (repeatable)
 *     -p HEXADDR        print this byte at each saved frame (repeatable)
 *     -c HEXADDR        count how often this byte changes (the frame rate)
 *     -w FILE.wav       record the sound                -t ntsc|pal
 *
 * The display part of the Atari really is emulated here - ANTIC, GTIA, DMA,
 * interrupts - so this answers the questions sim6502.py cannot.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libatari800.h"
extern int Colours_table[256];

static void le(FILE *f, unsigned v, int n) { while (n--) { fputc(v & 255, f); v >>= 8; } }

int main(int argc, char **argv)
{
	int want[512], nw = 0, every = 0, kf[64], kc[64], nk = 0, pk[32], np = 0;
	int cnt = -1, last = -1, changes = 0, total, i, f;
	unsigned long wavn = 0;
	const char *dir = "."; const char *wavname = NULL, *tv = "-pal"; FILE *wav = NULL;
	if (argc < 3) { fprintf(stderr, "usage: shot prog.xex frames [options]\n"); return 2; }
	total = atoi(argv[2]);
	for (i = 3; i + 1 < argc; i += 2) {
		char *v = argv[i + 1];
		switch (argv[i][1]) {
		case 'o': dir = v; break;
		case 'e': every = atoi(v); break;
		case 's': for (v = strtok(v, ","); v && nw < 512; v = strtok(NULL, ",")) want[nw++] = atoi(v); break;
		case 'k': kf[nk] = atoi(v); kc[nk++] = strchr(v, ':')[1]; break;
		case 'p': pk[np++] = strtol(v, NULL, 16); break;
		case 'c': cnt = strtol(v, NULL, 16); break;
		case 'w': wavname = v; break;
		case 't': tv = v[0] == 'n' ? "-ntsc" : "-pal"; break;
		}
	}
	{
		char *av[] = { "atari800", "-config", "/dev/null", "-xl", (char *)tv, "-basic",
		               "-xl-rev", "altirra", "-sound", "-dsprate", "44100", "-audio16", NULL };
		int ac = 0; while (av[ac]) ac++;
		if (!libatari800_init(ac, av)) { fprintf(stderr, "init failed\n"); return 1; }
	}
	if (!libatari800_reboot_with_file(argv[1])) { fprintf(stderr, "cannot load %s\n", argv[1]); return 1; }
	if (wavname) { wav = fopen(wavname, "wb"); for (i = 0; i < 44; i++) fputc(0, wav); }
	input_template_t in;
	for (f = 1; f <= total; f++) {
		int save = every && f % every == 0;
		libatari800_clear_input_array(&in);
		for (i = 0; i < nk; i++) if (f >= kf[i] && f < kf[i] + 4) in.keychar = kc[i];
		libatari800_next_frame(&in);
		if (libatari800_error_code && !(libatari800_error_code == 4 && f < 100)) {   /* no display list yet while the OS boots */ fprintf(stderr, "frame %d: emulator error %d\n", f, libatari800_error_code); return 1; }
		UBYTE *m = libatari800_get_main_memory_ptr();
		if (cnt >= 0) { if (last >= 0 && m[cnt] != last) changes++; last = m[cnt]; }
		if (wav) wavn += fwrite(libatari800_get_sound_buffer(), 1, libatari800_get_sound_buffer_len(), wav);
		for (i = 0; i < nw; i++) save |= want[i] == f;
		if (!save) continue;
		if (np) { printf("f%d", f); for (i = 0; i < np; i++) printf(" %04X=%02X", pk[i], m[pk[i]]); puts(""); }
		char name[600]; snprintf(name, sizeof name, "%s/fr%05d.ppm", dir, f);
		FILE *o = fopen(name, "wb"); if (!o) { perror(name); return 1; }
		UBYTE *s = libatari800_get_screen_ptr();
		fprintf(o, "P6 336 240 255\n");
		for (int y = 0; y < 240; y++) for (int x = 24; x < 360; x++) {
			int c = Colours_table[s[y * 384 + x]];
			fputc(c >> 16 & 255, o); fputc(c >> 8 & 255, o); fputc(c & 255, o);
		}
		fclose(o);
	}
	if (cnt >= 0) printf("changes of %04X: %d in %d frames = %.1f per second (PAL)\n", cnt, changes, total, changes * 50.0 / total);
	if (wav) {
		int ch = libatari800_get_num_sound_channels(), r = libatari800_get_sound_frequency(), b = libatari800_get_sound_sample_size();
		rewind(wav); fputs("RIFF", wav); le(wav, wavn + 36, 4); fputs("WAVEfmt ", wav); le(wav, 16, 4);
		le(wav, 1, 2); le(wav, ch, 2); le(wav, r, 4); le(wav, r * ch * b, 4); le(wav, ch * b, 2); le(wav, b * 8, 2);
		fputs("data", wav); le(wav, wavn, 4); fclose(wav);
	}
	return 0;
}
