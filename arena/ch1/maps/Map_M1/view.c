/* view.c: draws triangles into colour, normal, depth. Built by view.py */
#include <math.h>
#include <string.h>
typedef struct { float x, y, w, u, v; } P;
typedef struct { int w, h; const unsigned char *p; } T;
/* tri: n x 3 x 5 (world x y z u v), nrm n x 3, col n x 4 (r g b a), tex n (or -1), flag: 1 = neon, 2 = both sides, 4 = see-through, 8 = cut out where the picture is clear */
void draw(int W, int H, float foc, const float *cam, int n, const float *tri, const float *nrm, const float *col, const int *tex, const int *flag, const T *TX, float *Z, float *C, float *N, float *E)
{
	for (int k = 0; k < n; k++) {
		const float *t = tri + 15 * k, *m = nrm + 3 * k;
		float d = 0;
		for (int a = 0; a < 3; a++) d += (cam[a] - t[a]) * m[a];
		float sgn = 1;
		if (d <= 0) { if (!(flag[k] & 2)) continue; sgn = -1; }
		float q[8][5]; int c = 0; float r[3][5];
		for (int i = 0; i < 3; i++) {
			float x = t[5 * i] - cam[0], y = t[5 * i + 1] - cam[1], z = t[5 * i + 2] - cam[2];
			r[i][0] = x * cam[3] + y * cam[4] + z * cam[5]; r[i][1] = x * cam[6] + y * cam[7] + z * cam[8]; r[i][2] = x * cam[9] + y * cam[10] + z * cam[11];
			r[i][3] = t[5 * i + 3]; r[i][4] = t[5 * i + 4];
		}
		for (int i = 0; i < 3; i++) { /* cut off what lies before the eye */
			float *a = r[i], *b = r[(i + 1) % 3]; const float near = 0.12f;
			if (a[2] > near) memcpy(q[c++], a, 20);
			if ((a[2] > near) != (b[2] > near)) { float f = (near - a[2]) / (b[2] - a[2]); for (int j = 0; j < 5; j++) q[c][j] = a[j] + (b[j] - a[j]) * f; c++; }
		}
		for (int i = 1; i + 1 < c; i++) {
			const float *v[3] = { q[0], q[i], q[i + 1] }; P s[3];
			for (int j = 0; j < 3; j++) { float w = 1 / v[j][2]; s[j].x = W * 0.5f + v[j][0] * w * foc; s[j].y = H * 0.5f - v[j][1] * w * foc; s[j].w = w; s[j].u = v[j][3] * w; s[j].v = v[j][4] * w; }
			float x0 = fminf(s[0].x, fminf(s[1].x, s[2].x)), x1 = fmaxf(s[0].x, fmaxf(s[1].x, s[2].x)), y0 = fminf(s[0].y, fminf(s[1].y, s[2].y)), y1 = fmaxf(s[0].y, fmaxf(s[1].y, s[2].y));
			int X0 = x0 < 0 ? 0 : (int)x0, X1 = x1 > W - 1 ? W - 1 : (int)x1, Y0 = y0 < 0 ? 0 : (int)y0, Y1 = y1 > H - 1 ? H - 1 : (int)y1;
			float den = (s[1].y - s[2].y) * (s[0].x - s[2].x) + (s[2].x - s[1].x) * (s[0].y - s[2].y);
			if (fabsf(den) < 1e-7f) continue;
			for (int y = Y0; y <= Y1; y++) for (int x = X0; x <= X1; x++) {
				float px = x + 0.5f, py = y + 0.5f;
				float a = ((s[1].y - s[2].y) * (px - s[2].x) + (s[2].x - s[1].x) * (py - s[2].y)) / den, b = ((s[2].y - s[0].y) * (px - s[2].x) + (s[0].x - s[2].x) * (py - s[2].y)) / den, g = 1 - a - b;
				if (a < 0 || b < 0 || g < 0) continue;
				float w = a * s[0].w + b * s[1].w + g * s[2].w; int o = y * W + x;
				if (w <= Z[o]) continue;
				float R = col[4 * k], G = col[4 * k + 1], B = col[4 * k + 2], A = col[4 * k + 3];
				if (tex[k] >= 0) {
					const T *X = TX + tex[k]; float u = (a * s[0].u + b * s[1].u + g * s[2].u) / w, vv = (a * s[0].v + b * s[1].v + g * s[2].v) / w;
					u -= floorf(u); vv -= floorf(vv);
					int ix = (int)(u * X->w), iy = (int)(vv * X->h); if (ix >= X->w) ix = X->w - 1; if (iy >= X->h) iy = X->h - 1;
					const unsigned char *p = X->p + 4 * (iy * X->w + ix);
					R *= p[0] / 255.f; G *= p[1] / 255.f; B *= p[2] / 255.f; A *= p[3] / 255.f;
				}
				if (flag[k] & 4) { if (A < 0.02f) continue; for (int j = 0; j < 3; j++) { float cc = j == 0 ? R : j == 1 ? G : B; C[3 * o + j] = C[3 * o + j] * (1 - A) + cc * A; } if (flag[k] & 1) E[o] = 1; continue; }
				Z[o] = w; C[3 * o] = R; C[3 * o + 1] = G; C[3 * o + 2] = B; N[3 * o] = m[0] * sgn; N[3 * o + 1] = m[1] * sgn; N[3 * o + 2] = m[2] * sgn; E[o] = flag[k] & 1;
			}
		}
	}
}
