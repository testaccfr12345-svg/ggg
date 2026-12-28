// fluid.c: a small 3D smoke and fire solver with its own camera. Makes the frames of our flipbook pictures (smoke, salt dust, fire).
// gcc -O3 -march=native -ffast-math -fopenmp fluid.c -o fluid -lm        ./fluid smoke|dust|fire OUT.raw
// OUT.raw = 16 frames of SIZE x SIZE pixels, 4 floats each (r g b alpha, colour not multiplied with alpha). make.py turns them into PNGs.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int NX, NY, NZ;
#define N ((size_t)NX * NY * NZ)
#define I(x, y, z) (((size_t)(z) * NY + (y)) * NX + (x))
typedef float *F;
static F u, v, w, u0, v0, w0, p, dv, dens, temp, a1, a2;
static F tc[2][3]; // two sets of coordinates that swim along with the stuff. They are begun anew in turns, else the small detail gets long streaks
static float share = 1; // how much the first set counts right now
static F from[3], to[3];

static F grid(void) { return calloc(N, sizeof(float)); }
static inline float clampf(float a, float lo, float hi) { return a < lo ? lo : a > hi ? hi : a; }
static inline float mix(float a, float b, float t) { return a + (b - a) * t; }
static inline float smooth(float a, float b, float x) { x = clampf((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x); }

// ---------------------------------------------------------------- noise
static inline unsigned hash3(int x, int y, int z, unsigned s) {
	unsigned h = s + 0x9E3779B9u;
	h ^= (unsigned)x * 0x85EBCA77u; h = (h << 13) | (h >> 19); h *= 0xC2B2AE3Du;
	h ^= (unsigned)y * 0x27D4EB2Fu; h = (h << 13) | (h >> 19); h *= 0x165667B1u;
	h ^= (unsigned)z * 0x9E3779B1u; h = (h << 13) | (h >> 19); h *= 0x85EBCA77u;
	h ^= h >> 15; h *= 0x2C1B3C6Du; h ^= h >> 13;
	return h;
}
static inline float grad(unsigned h, float x, float y, float z) {
	static const float G[12][3] = {{1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1}};
	const float *g = G[(h >> 8) % 12];
	return g[0] * x + g[1] * y + g[2] * z;
}
static float noise(float x, float y, float z, unsigned s) { // -1 .. 1
	int xi = (int)floorf(x), yi = (int)floorf(y), zi = (int)floorf(z);
	float fx = x - xi, fy = y - yi, fz = z - zi;
	float U = fx * fx * fx * (fx * (fx * 6 - 15) + 10), V = fy * fy * fy * (fy * (fy * 6 - 15) + 10), W = fz * fz * fz * (fz * (fz * 6 - 15) + 10);
	float r[2];
	for (int k = 0; k < 2; k++) {
		float a = grad(hash3(xi, yi, zi + k, s), fx, fy, fz - k), b = grad(hash3(xi + 1, yi, zi + k, s), fx - 1, fy, fz - k);
		float c = grad(hash3(xi, yi + 1, zi + k, s), fx, fy - 1, fz - k), d = grad(hash3(xi + 1, yi + 1, zi + k, s), fx - 1, fy - 1, fz - k);
		r[k] = mix(mix(a, b, U), mix(c, d, U), V);
	}
	return mix(r[0], r[1], W);
}
static float fbm(float x, float y, float z, int oct, unsigned s) {
	float a = 1, f = 1, r = 0, n = 0;
	for (int i = 0; i < oct; i++) { r += a * noise(x * f, y * f, z * f, s + i * 101); n += a; a *= 0.55f; f *= 2.03f; }
	return r / n;
}

// ---------------------------------------------------------------- solver
static inline float at(const float *f, float x, float y, float z) {
	x = clampf(x, 0, NX - 1.001f); y = clampf(y, 0, NY - 1.001f); z = clampf(z, 0, NZ - 1.001f);
	int xi = (int)x, yi = (int)y, zi = (int)z;
	float fx = x - xi, fy = y - yi, fz = z - zi;
	size_t i = I(xi, yi, zi), sy = NX, sz = (size_t)NX * NY;
	float a = mix(mix(f[i], f[i + 1], fx), mix(f[i + sy], f[i + sy + 1], fx), fy);
	float b = mix(mix(f[i + sz], f[i + sz + 1], fx), mix(f[i + sz + sy], f[i + sz + sy + 1], fx), fy);
	return mix(a, b, fz);
}
static void trace(float dt, F *o) { // where the stuff in each cell was dt ago
	#pragma omp parallel for schedule(static)
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
		size_t i = I(x, y, z);
		float mx = x - 0.5f * dt * u0[i], my = y - 0.5f * dt * v0[i], mz = z - 0.5f * dt * w0[i];
		o[0][i] = x - dt * at(u0, mx, my, mz); o[1][i] = y - dt * at(v0, mx, my, mz); o[2][i] = z - dt * at(w0, mx, my, mz);
	}
}
static void advect(F f, int sharp) {
	#pragma omp parallel for schedule(static)
	for (size_t i = 0; i < N; i++) a1[i] = at(f, from[0][i], from[1][i], from[2][i]);
	if (!sharp) { memcpy(f, a1, N * sizeof(float)); return; }
	size_t sy = NX, sz = (size_t)NX * NY;
	#pragma omp parallel for schedule(static)
	for (size_t i = 0; i < N; i++) {
		float back = at(a1, to[0][i], to[1][i], to[2][i]);
		int xi = (int)clampf(from[0][i], 0, NX - 2), yi = (int)clampf(from[1][i], 0, NY - 2), zi = (int)clampf(from[2][i], 0, NZ - 2);
		size_t j = I(xi, yi, zi);
		float lo = 1e9f, hi = -1e9f;
		for (int k = 0; k < 8; k++) { float q = f[j + (k & 1) + (k >> 1 & 1) * sy + (k >> 2) * sz]; if (q < lo) lo = q; if (q > hi) hi = q; }
		a2[i] = clampf(a1[i] + 0.5f * (f[i] - back), lo, hi);
	}
	memcpy(f, a2, N * sizeof(float));
}
static void project(int its, int floor_, float swell) { // swell = how much the smoke itself grows per step
	#pragma omp parallel for schedule(static)
	for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) {
		size_t i = I(x, y, z);
		dv[i] = 0.5f * (u[i + 1] - u[i - 1] + v[i + NX] - v[i - NX] + w[i + (size_t)NX * NY] - w[i - (size_t)NX * NY]) - swell * clampf(dens[i], 0, 1);
	}
	size_t sz = (size_t)NX * NY;
	for (int it = 0; it < its; it++) for (int col = 0; col < 2; col++) {
		#pragma omp parallel for schedule(static)
		for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1 + ((y + z + col) & 1); x < NX - 1; x += 2) {
			size_t i = I(x, y, z);
			float below = (floor_ && y == 1) ? p[i] : p[i - NX];
			float r = (p[i - 1] + p[i + 1] + below + p[i + NX] + p[i - sz] + p[i + sz] - dv[i]) / 6.0f;
			p[i] += 1.75f * (r - p[i]);
		}
	}
	#pragma omp parallel for schedule(static)
	for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) {
		size_t i = I(x, y, z);
		u[i] -= 0.5f * (p[i + 1] - p[i - 1]);
		v[i] -= 0.5f * (p[i + NX] - ((floor_ && y == 1) ? p[i] : p[i - NX]));
		w[i] -= 0.5f * (p[i + sz] - p[i - sz]);
		if (floor_ && y == 1 && v[i] < 0) v[i] = 0;
	}
}
static void curl_up(float eps, float dt) { // vorticity confinement: keeps the small rolls alive
	size_t sz = (size_t)NX * NY;
	static F wx, wy, wz, m;
	if (!wx) { wx = grid(); wy = grid(); wz = grid(); m = grid(); }
	#pragma omp parallel for schedule(static)
	for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) {
		size_t i = I(x, y, z);
		wx[i] = 0.5f * (w[i + NX] - w[i - NX] - v[i + sz] + v[i - sz]);
		wy[i] = 0.5f * (u[i + sz] - u[i - sz] - w[i + 1] + w[i - 1]);
		wz[i] = 0.5f * (v[i + 1] - v[i - 1] - u[i + NX] + u[i - NX]);
		m[i] = sqrtf(wx[i] * wx[i] + wy[i] * wy[i] + wz[i] * wz[i]);
	}
	#pragma omp parallel for schedule(static)
	for (int z = 2; z < NZ - 2; z++) for (int y = 2; y < NY - 2; y++) for (int x = 2; x < NX - 2; x++) {
		size_t i = I(x, y, z);
		float gx = m[i + 1] - m[i - 1], gy = m[i + NX] - m[i - NX], gz = m[i + sz] - m[i - sz], l = sqrtf(gx * gx + gy * gy + gz * gz) + 1e-5f;
		gx /= l; gy /= l; gz /= l;
		u[i] += dt * eps * (gy * wz[i] - gz * wy[i]);
		v[i] += dt * eps * (gz * wx[i] - gx * wz[i]);
		w[i] += dt * eps * (gx * wy[i] - gy * wx[i]);
	}
}
static void stir(float amp, float freq, unsigned seed, int only) { // curl noise: swirls without sources. only = only inside of the smoke
	float e = 0.6f;
	#pragma omp parallel for schedule(static)
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
		size_t i = I(x, y, z);
		float k = only ? clampf(dens[i] * 1.5f, 0, 1) : 1;
		if (k <= 0) continue;
		float X = x * freq, Y = y * freq, Z = z * freq, d = e * freq;
		#define P(s, a, b, c) fbm(X + a, Y + b, Z + c, 2, seed + s)
		float dzdy = P(2, 0, d, 0) - P(2, 0, -d, 0), dydz = P(1, 0, 0, d) - P(1, 0, 0, -d);
		float dxdz = P(0, 0, 0, d) - P(0, 0, 0, -d), dzdx = P(2, d, 0, 0) - P(2, -d, 0, 0);
		float dydx = P(1, d, 0, 0) - P(1, -d, 0, 0), dxdy = P(0, 0, d, 0) - P(0, 0, -d, 0);
		float q = amp * k / (2 * d);
		u[i] += q * (dzdy - dydz); v[i] += q * (dxdz - dzdx); w[i] += q * (dydx - dxdy);
	}
}

// ---------------------------------------------------------------- the camera
#define SIZE 256
static int SUB = 2;
typedef struct { float detail, freq, cut, sigma, key[3], keyPow, amb, lump; } Look;
// small detail: soft lumps (cauliflower) or threads, from noise that swims along
static inline float detail(const Look *L, const F *c, float X, float Y, float Z, int oct, int on) {
	float n = 0;
	for (int k = 0; k < 2; k++) {
		float q = k ? 1 - share : share;
		if (q < 0.02f) continue;
		const F *t = tc[k];
		float x, y, z;
		if (on) { size_t i = I((int)X, (int)Y, (int)Z); x = t[0][i]; y = t[1][i]; z = t[2][i]; }
		else { x = at(t[0], X, Y, Z); y = at(t[1], X, Y, Z); z = at(t[2], X, Y, Z); }
		float f = L->freq, a = 1, r = 0, m = 0;
		for (int o = 0; o < oct; o++) {
			float v = noise(x * f, y * f, z * f, 77 + o * 31 + k * 500);
			r += a * mix(1.5f * v, 0.55f - 2.0f * fabsf(v), L->lump); m += a; a *= 0.52f; f *= 2.1f;
		}
		n += q * r / m;
	}
	return n;
	(void)c;
}
// smoke: light from the upper left in front, shadow in itself, a little light from everywhere
static void shoot(const Look *L, float cx, float cy, float half, float *out) {
	static F lit, sky, fine;
	if (!lit) { lit = grid(); sky = grid(); fine = grid(); }
	float len = sqrtf(L->key[0] * L->key[0] + L->key[1] * L->key[1] + L->key[2] * L->key[2]);
	float lx = L->key[0] / len, ly = L->key[1] / len, lz = L->key[2] / len;
	#pragma omp parallel for schedule(dynamic, 2)
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
		size_t i = I(x, y, z);
		float d = dens[i];
		if (d > 0.004f) d = fmaxf(0, d * (1 + L->detail * detail(L, 0, x, y, z, 3, 1)) - L->cut);
		fine[i] = d;
	}
	#pragma omp parallel for schedule(dynamic, 2)
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
		size_t i = I(x, y, z);
		float s = 0, q = 0, st = 1.6f;
		lit[i] = sky[i] = 1;
		int near = x > 0 && y > 0 && z > 0 && x < NX - 1 && y < NY - 1 && z < NZ - 1 && (fine[i] > 0.0005f || fine[i + 1] > 0.0005f || fine[i - 1] > 0.0005f || fine[i + NX] > 0.0005f || fine[i - NX] > 0.0005f);
		if (!near) continue;
		for (int k = 1; k <= 30; k++) {
			float X = x + lx * st * k, Y = y + ly * st * k, Z = z + lz * st * k;
			if (X < 0 || Y < 0 || Z < 0 || X > NX - 2 || Y > NY - 2 || Z > NZ - 2) break;
			s += fine[I((int)X, (int)Y, (int)Z)] * st;
		}
		for (int k = 1; k <= 12; k++) { // the open sky: straight up and a bit to the front
			float Y = y + 2.2f * k, Z = z + 1.1f * k;
			if (Y > NY - 2 || Z > NZ - 2) break;
			q += fine[I(x, (int)Y, (int)Z)] * 2.2f;
		}
		lit[i] = 0.72f * expf(-L->sigma * 0.50f * s) + 0.28f * expf(-L->sigma * 0.10f * s); // the second one = light that bounced around inside
		sky[i] = expf(-L->sigma * 0.16f * q);
	}
	int S = SIZE * SUB;
	float *big = calloc((size_t)S * S * 4, sizeof(float));
	#pragma omp parallel for schedule(dynamic, 8)
	for (int py = 0; py < S; py++) for (int px = 0; px < S; px++) {
		float X = cx + ((px + 0.5f) / S * 2 - 1) * half, Y = cy - ((py + 0.5f) / S * 2 - 1) * half;
		if (X < 0 || Y < 0 || X > NX - 1 || Y > NY - 1) continue;
		float T = 1, C = 0;
		for (float Z = NZ - 1.5f; Z > 0.5f && T > 0.01f; Z -= 0.75f) {
			float d = at(dens, X, Y, Z);
			if (d < 0.004f) continue;
			d = fmaxf(0, d * (1 + L->detail * detail(L, 0, X, Y, Z, 4, 0)) - L->cut);
			if (d <= 0) continue;
			float a = 1 - expf(-L->sigma * d * 0.75f);
			float c = L->keyPow * at(lit, X, Y, Z) + L->amb * at(sky, X, Y, Z);
			C += T * a * c; T *= 1 - a;
		}
		float *o = big + ((size_t)py * S + px) * 4;
		o[0] = C; o[3] = 1 - T; // multiplied with alpha for now
	}
	for (int y = 0; y < SIZE; y++) for (int x = 0; x < SIZE; x++) {
		float c = 0, a = 0;
		for (int k = 0; k < SUB * SUB; k++) { float *q = big + (((size_t)y * SUB + k / SUB) * S + x * SUB + k % SUB) * 4; c += q[0]; a += q[3]; }
		c /= SUB * SUB; a /= SUB * SUB;
		float *o = out + ((size_t)y * SIZE + x) * 4, g = a > 1e-4f ? c / a : 0;
		o[0] = o[1] = o[2] = g; o[3] = a;
	}
	free(big);
}
// fire: every hot place shines by itself, soot in front of it takes a little away. Colours: a ramp from dull red to yellow white
static void glow(float cy, float half, float *out) {
	int S = SIZE * SUB;
	float *big = calloc((size_t)S * S * 4, sizeof(float));
	#pragma omp parallel for schedule(dynamic, 8)
	for (int py = 0; py < S; py++) for (int px = 0; px < S; px++) {
		float X = NX * 0.5f + ((px + 0.5f) / S * 2 - 1) * half, Y = cy - ((py + 0.5f) / S * 2 - 1) * half;
		if (X < 0 || Y < 0 || X > NX - 1 || Y > NY - 1) continue;
		float R = 0, G = 0, B = 0, T = 1;
		for (float Z = NZ - 1.5f; Z > 0.5f; Z -= 0.5f) {
			float t = at(temp, X, Y, Z), s = at(dens, X, Y, Z);
			if (t > 0.05f) {
				float n = fbm(at(tc[0][0], X, Y, Z) * 0.16f, at(tc[0][1], X, Y, Z) * 0.16f, at(tc[0][2], X, Y, Z) * 0.16f, 3, 9);
				t = clampf(t * (1 + 0.55f * n), 0, 1.3f);
				float e = smooth(0.16f, 0.95f, t); e *= e;
				float q = 0.085f * T * 0.5f;
				R += q * 3.2f * powf(e, 0.55f) * smooth(0.10f, 0.35f, t);
				G += q * 2.6f * e;
				B += q * 1.9f * e * e * e;
			}
			T *= expf(-0.004f * s);
		}
		float *o = big + ((size_t)py * S + px) * 4;
		o[0] = R; o[1] = G; o[2] = B;
	}
	for (int y = 0; y < SIZE; y++) for (int x = 0; x < SIZE; x++) {
		float c[3] = {0, 0, 0};
		for (int k = 0; k < SUB * SUB; k++) { float *q = big + (((size_t)y * SUB + k / SUB) * S + x * SUB + k % SUB) * 4; for (int j = 0; j < 3; j++) c[j] += q[j] / (SUB * SUB); }
		float *o = out + ((size_t)y * SIZE + x) * 4;
		for (int j = 0; j < 3; j++) o[j] = 1 - expf(-c[j] * 1.35f);
		o[3] = clampf(fmaxf(o[0], fmaxf(o[1], o[2])) * 1.05f, 0, 1);
		if (o[3] > 1e-4f) for (int j = 0; j < 3; j++) o[j] = clampf(o[j] / o[3], 0, 1);
	}
	free(big);
}

// ---------------------------------------------------------------- the three pictures
static void anew(int k) { // coordinates back to where the stuff is now
	#pragma omp parallel for
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) { size_t i = I(x, y, z); tc[k][0][i] = x + k * 37.7f; tc[k][1][i] = y; tc[k][2][i] = z; }
}
static void make(int nx, int ny, int nz) {
	NX = nx; NY = ny; NZ = nz;
	F *all[] = {&u, &v, &w, &u0, &v0, &w0, &p, &dv, &dens, &temp, &a1, &a2, &from[0], &from[1], &from[2], &to[0], &to[1], &to[2]};
	for (size_t i = 0; i < sizeof all / sizeof *all; i++) *all[i] = grid();
	for (int k = 0; k < 6; k++) tc[k / 3][k % 3] = grid();
	anew(0); anew(1);
}
static void flow(int sets) { // everything swims one step on
	memcpy(u0, u, N * 4); memcpy(v0, v, N * 4); memcpy(w0, w, N * 4);
	trace(1, from); trace(-1, to);
	advect(dens, 1); advect(temp, 1);
	for (int k = 0; k < 3 * sets; k++) advect(tc[k / 3][k % 3], 1);
	advect(u, 0); advect(v, 0); advect(w, 0);
}
static void around(float *cx, float *cy, float *half) { // the frame that just holds the smoke
	double s = 0, sx = 0, sy = 0;
	float *col = calloc(NX, 4), *row = calloc(NY, 4);
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) { float d = dens[I(x, y, z)]; if (d < 0.05f) continue; s += d; sx += d * x; sy += d * y; col[x] += d; row[y] += d; }
	int x0 = 0, x1 = NX - 1, y0 = 0, y1 = NY - 1;
	double c = 0, q = s * 0.004;
	for (c = 0; x0 < NX && (c += col[x0]) < q; x0++);
	for (c = 0; x1 > 0 && (c += col[x1]) < q; x1--);
	for (c = 0; y0 < NY && (c += row[y0]) < q; y0++);
	for (c = 0; y1 > 0 && (c += row[y1]) < q; y1--);
	*cx = 0.5f * (x0 + x1); *cy = 0.5f * (y0 + y1); *half = 0.5f * fmaxf(x1 - x0, y1 - y0) * 1.10f + 1;
	free(col); free(row); (void)sx; (void)sy;
}

int main(int argc, char **argv) {
	const char *what = argv[1];
	float *out = calloc((size_t)16 * SIZE * SIZE * 4, sizeof(float));
	int quick = argc > 3 && !strcmp(argv[3], "quick"); // small and rough, to look at the numbers
	if (quick) SUB = 1;
	#define FRAME(k) (out + (size_t)(k) * SIZE * SIZE * 4)
	if (!strcmp(what, "smoke") || !strcmp(what, "dust")) {
		int dust = what[0] == 'd';
		int g = quick ? 76 : 132;
		make(g, g + g / 8, g - g / 6);
		float R = g * (dust ? 0.13f : 0.215f), cx = NX * 0.5f, cy = NY * 0.44f, cz = NZ * 0.5f, S = g / 132.0f;
		unsigned seed = dust ? 4021 : 917;
		#pragma omp parallel for
		for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
			float X = (x - cx) / R, Y = (y - cy) / R, Z = (z - cz) / R, r = sqrtf(X * X + Y * Y + Z * Z) + 1e-4f;
			float n = fbm(X / r * 1.5f + 9, Y / r * 1.5f, Z / r * 1.5f, 3, seed) * (dust ? 1.1f : 0.7f) + 0.45f * fbm(X * 2.2f, Y * 2.2f + 5, Z * 2.2f, 3, seed + 3);
			float d = smooth(1.12f, 0.78f, r / (1 + n));
			dens[I(x, y, z)] = d; temp[I(x, y, z)] = d;
		}
		stir((dust ? 5.5f : 3.0f) * S, 7.0f / g, seed + 20, 0);
		int warm = dust ? 6 : 26, steps = dust ? 78 : 104, next = 0, turn = 28; // turn = steps until a set of coordinates begins anew
		Look L = {1.05f, 9.0f / g, 0, 30.0f / g, {-0.62f, 0.72f, 0.52f}, 0.95f, 0.30f, 0.85f};
		if (dust) { L.detail = 1.25f; L.freq = 15.0f / g; L.sigma = 15.0f / g; L.keyPow = 0.70f; L.amb = 0.46f; L.lump = 0.15f; }
		for (int s = 0; s <= steps; s++) {
			if (s % turn == 0) anew(0);
			if (s % turn == turn / 2) anew(1);
			share = 1 - fabsf(2.0f * (s % turn) / turn - 1);
			if (next < 16 && s >= warm + (steps - warm) * (dust ? powf(next / 15.0f, 1.3f) : next / 15.0f) - 1e-3f) {
				float age = next / 15.0f, X, Y, H;
				L.cut = dust ? 0.02f + 0.50f * age * age : 0.02f + 0.34f * age * age;
				L.sigma = (dust ? mix(17, 9, age) : mix(34, 13, age)) / g;
				around(&X, &Y, &H);
				shoot(&L, X, Y, H, FRAME(next));
				fprintf(stderr, "%s frame %d step %d half %.2f\n", what, next, s, H / g);
				next++;
			}
			flow(2);
			#pragma omp parallel for
			for (size_t i = 0; i < N; i++) { v[i] += (dust ? 0.003f : 0.009f) * temp[i] * S; temp[i] *= 0.985f; float k = dust ? 0.965f : 0.985f; u[i] *= k; v[i] *= k; w[i] *= k; }
			if (s % 7 == 3) stir((dust ? 0.75f : 0.55f) * S, (dust ? 11.0f : 8.0f) / g, seed + 40 + s, 1);
			curl_up(dust ? 0.30f : 0.24f, 1);
			project(quick ? 24 : 34, 0, dust ? 0.080f * expf(-s / 9.0f) + 0.004f : 0.016f * expf(-s / 40.0f) + 0.002f);
		}
	} else { // fire: a bed of burning boards, seen from the side. 16 frames that go round
		int g = quick ? 64 : 112;
		make(g, g + g / 4, g / 2);
		int warm = quick ? 90 : 170, every = 3, first = warm, total = warm + every * 22;
		float *more = calloc((size_t)22 * SIZE * SIZE * 4, sizeof(float));
		int got = 0;
		for (int s = 0; s < total; s++) {
			float tm = s * 0.055f;
			#pragma omp parallel for
			for (int z = 0; z < NZ; z++) for (int y = 1; y < 6; y++) for (int x = 0; x < NX; x++) {
				float X = (x - NX * 0.5f) / (NX * 0.36f), Z = (z - NZ * 0.5f) / (NZ * 0.30f), r = X * X + Z * Z;
				if (r > 1) continue;
				float n = 0.5f + 1.1f * fbm(x * 9.0f / g, tm * 1.3f, z * 9.0f / g, 3, 5) + 0.7f * noise(x * 4.0f / g, tm * 0.7f, 3, 8);
				float k = clampf(n, 0, 1) * smooth(1, 0.55f, r) * smooth(6, 3, y);
				size_t i = I(x, y, z);
				temp[i] = fmaxf(temp[i], k * 1.25f); dens[i] = fmaxf(dens[i], k * 0.6f);
				tc[0][0][i] = x; tc[0][1][i] = y - s * 1.2f; tc[0][2][i] = z; // new stuff brings new detail
			}
			flow(1);
			float cool = quick ? 0.020f : 0.0125f;
			#pragma omp parallel for
			for (size_t i = 0; i < N; i++) {
				float t = temp[i];
				v[i] += 0.115f * t * g / 112; temp[i] = fmaxf(0, t - cool * (0.35f + 1.6f * (1 - t) * (1 - t))); dens[i] *= 0.985f;
				u[i] *= 0.996f; v[i] *= 0.996f; w[i] *= 0.996f;
			}
			if (s % 4 == 0) stir(0.42f * g / 112, 10.0f / g, 700 + s, 1);
			curl_up(0.34f, 1);
			project(quick ? 22 : 30, 1, 0);
			if (s >= first && (s - first) % every == 0 && got < 22) { glow(g * 0.43f, g * 0.43f, more + (size_t)got * SIZE * SIZE * 4); fprintf(stderr, "fire frame %d\n", got); got++; }
		}
		for (int k = 0; k < 16; k++) { // the last six go over into what was before the first one
			float *a = more + (size_t)(k + 6) * SIZE * SIZE * 4, *b = more + (size_t)(k - 10) * SIZE * SIZE * 4;
			float t = k < 10 ? 0 : smooth(0, 1, (k - 9) / 7.0f);
			for (size_t i = 0; i < (size_t)SIZE * SIZE * 4; i += 4) {
				float A = a[i + 3], Bq = t > 0 ? b[i + 3] : 0, al = A * (1 - t) + Bq * t;
				for (int j = 0; j < 3; j++) FRAME(k)[i + j] = al > 1e-4f ? (a[i + j] * A * (1 - t) + (t > 0 ? b[i + j] * Bq * t : 0)) / al : 0;
				FRAME(k)[i + 3] = al;
			}
		}
	}
	FILE *f = fopen(argv[2], "wb");
	fwrite(out, sizeof(float), (size_t)16 * SIZE * SIZE * 4, f);
	fclose(f);
	return 0;
}
