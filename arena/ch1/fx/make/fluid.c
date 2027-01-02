// fluid.c: a small 3D fire: hot air in a box of cells that rises, cools and curls, and a camera that looks at it. Makes the frames of FxFire. (Smoke and dust: puff.c)
// gcc -O3 -march=native -ffast-math -fopenmp fluid.c -o fluid -lm        ./fluid fire OUT.raw [quick]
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
static F tc[3]; // coordinates that swim along with the hot stuff: they carry the small detail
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
static void project(int its) { // nothing is lost and nothing piles up. The floor is closed
	#pragma omp parallel for schedule(static)
	for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) {
		size_t i = I(x, y, z);
		dv[i] = 0.5f * (u[i + 1] - u[i - 1] + v[i + NX] - v[i - NX] + w[i + (size_t)NX * NY] - w[i - (size_t)NX * NY]);
	}
	size_t sz = (size_t)NX * NY;
	for (int it = 0; it < its; it++) for (int col = 0; col < 2; col++) {
		#pragma omp parallel for schedule(static)
		for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1 + ((y + z + col) & 1); x < NX - 1; x += 2) {
			size_t i = I(x, y, z);
			float below = (y == 1) ? p[i] : p[i - NX];
			float r = (p[i - 1] + p[i + 1] + below + p[i + NX] + p[i - sz] + p[i + sz] - dv[i]) / 6.0f;
			p[i] += 1.75f * (r - p[i]);
		}
	}
	#pragma omp parallel for schedule(static)
	for (int z = 1; z < NZ - 1; z++) for (int y = 1; y < NY - 1; y++) for (int x = 1; x < NX - 1; x++) {
		size_t i = I(x, y, z);
		u[i] -= 0.5f * (p[i + 1] - p[i - 1]);
		v[i] -= 0.5f * (p[i + NX] - ((y == 1) ? p[i] : p[i - NX]));
		w[i] -= 0.5f * (p[i + sz] - p[i - sz]);
		if (y == 1 && v[i] < 0) v[i] = 0;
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
static void stir(float amp, float freq, unsigned seed) { // curl noise: swirls without sources, only where something burns
	float e = 0.6f;
	#pragma omp parallel for schedule(static)
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) {
		size_t i = I(x, y, z);
		float k = clampf(dens[i] * 1.5f, 0, 1);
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
				float n = fbm(at(tc[0], X, Y, Z) * 0.16f, at(tc[1], X, Y, Z) * 0.16f, at(tc[2], X, Y, Z) * 0.16f, 3, 9);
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

// ---------------------------------------------------------------- the fire
static void make(int nx, int ny, int nz) {
	NX = nx; NY = ny; NZ = nz;
	F *all[] = {&u, &v, &w, &u0, &v0, &w0, &p, &dv, &dens, &temp, &a1, &a2, &from[0], &from[1], &from[2], &to[0], &to[1], &to[2]};
	for (size_t i = 0; i < sizeof all / sizeof *all; i++) *all[i] = grid();
	for (int k = 0; k < 3; k++) tc[k] = grid();
	#pragma omp parallel for
	for (int z = 0; z < NZ; z++) for (int y = 0; y < NY; y++) for (int x = 0; x < NX; x++) { size_t i = I(x, y, z); tc[0][i] = x; tc[1][i] = y; tc[2][i] = z; }
}
static void flow(void) { // everything swims one step on
	memcpy(u0, u, N * 4); memcpy(v0, v, N * 4); memcpy(w0, w, N * 4);
	trace(1, from); trace(-1, to);
	advect(dens, 1); advect(temp, 1);
	for (int k = 0; k < 3; k++) advect(tc[k], 1);
	advect(u, 0); advect(v, 0); advect(w, 0);
}
int main(int argc, char **argv) { // a bed of burning boards, seen from the side. 16 frames that go round
	if (argc < 3) return 1;
	float *out = calloc((size_t)16 * SIZE * SIZE * 4, sizeof(float));
	int quick = argc > 3 && !strcmp(argv[3], "quick"); // small and rough, to look at the numbers
	if (quick) SUB = 1;
	#define FRAME(k) (out + (size_t)(k) * SIZE * SIZE * 4)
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
			tc[0][i] = x; tc[1][i] = y - s * 1.2f; tc[2][i] = z; // new stuff brings new detail
		}
		flow();
		float cool = quick ? 0.020f : 0.0125f;
		#pragma omp parallel for
		for (size_t i = 0; i < N; i++) {
			float t = temp[i];
			v[i] += 0.115f * t * g / 112; temp[i] = fmaxf(0, t - cool * (0.35f + 1.6f * (1 - t) * (1 - t))); dens[i] *= 0.985f;
			u[i] *= 0.996f; v[i] *= 0.996f; w[i] *= 0.996f;
		}
		if (s % 4 == 0) stir(0.42f * g / 112, 10.0f / g, 700 + s);
		curl_up(0.34f, 1);
		project(quick ? 22 : 30);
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
	FILE *f = fopen(argv[2], "wb");
	fwrite(out, sizeof(float), (size_t)16 * SIZE * SIZE * 4, f);
	fclose(f);
	return 0;
}
