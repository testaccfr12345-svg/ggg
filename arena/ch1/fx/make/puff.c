// puff.c: one cloud that rolls, swells and comes apart, 16 frames. Heavy smoke or salt dust, for the flipbooks FxSmoke and FxDust.
// gcc -O3 -march=native -ffast-math -fopenmp puff.c -o puff -lm        ./puff smoke|dust OUT.raw [quick]
// No solver: every point is turned back through a crowd of slow whirls to where it was at the start, and there the cloud is a ball with lumps
// (Worley noise). So nothing smears and every frame is as sharp as the first one.
// smoke: the picture holds TWO lights. Red = fire from below, blue = sky from above on the left, green = both. The Color of the emitter chooses:
// orange shows the side to the fire, blue grey the side to the sky. dust: one light, neutral.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define SIZE 256
static int SUB = 2;
static inline float clampf(float a, float lo, float hi) { return a < lo ? lo : a > hi ? hi : a; }
static inline float mix(float a, float b, float t) { return a + (b - a) * t; }
static inline float smooth(float a, float b, float x) { x = clampf((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x); }
static unsigned rs = 1;
static float rnd(void) { rs ^= rs << 13; rs ^= rs >> 17; rs ^= rs << 5; return (rs & 0xFFFFFF) / 16777216.0f; }

// ---------------------------------------------------------------- noise in two boxes that repeat: lumps (cells) and soft clouds
#define V 128
static float *cells, *soft;
static void fill(void) {
	cells = malloc(sizeof(float) * V * V * V); soft = malloc(sizeof(float) * V * V * V);
	memset(cells, 0, sizeof(float) * V * V * V); memset(soft, 0, sizeof(float) * V * V * V);
	float amp = 0.62f;
	for (int o = 0; o < 3; o++, amp *= 0.42f) { // 1 in the middle of a lump, 0 in the cracks
		int c = 8 << o;
		float *P = malloc(sizeof(float) * c * c * c * 3);
		for (int i = 0; i < c * c * c * 3; i++) P[i] = rnd();
		#pragma omp parallel for schedule(static)
		for (int z = 0; z < V; z++) for (int y = 0; y < V; y++) for (int x = 0; x < V; x++) {
			float X = (x + 0.5f) * c / V, Y = (y + 0.5f) * c / V, Z = (z + 0.5f) * c / V, best = 9;
			int xi = (int)X, yi = (int)Y, zi = (int)Z;
			for (int k = 0; k < 27; k++) {
				int a = xi + k % 3 - 1, b = yi + k / 3 % 3 - 1, d = zi + k / 9 - 1;
				float *q = P + ((((d + c) % c) * c + (b + c) % c) * c + (a + c) % c) * 3;
				float dx = a + q[0] - X, dy = b + q[1] - Y, dz = d + q[2] - Z, l = dx * dx + dy * dy + dz * dz;
				if (l < best) best = l;
			}
			cells[(z * V + y) * V + x] += amp * clampf(1 - best / 0.95f, 0, 1);
		}
		free(P);
	}
	amp = 0.55f;
	for (int o = 0; o < 4; o++, amp *= 0.55f) {
		int c = 6 << o;
		float *P = malloc(sizeof(float) * c * c * c);
		for (int i = 0; i < c * c * c; i++) P[i] = rnd() * 2 - 1;
		#pragma omp parallel for schedule(static)
		for (int z = 0; z < V; z++) for (int y = 0; y < V; y++) for (int x = 0; x < V; x++) {
			float X = (x + 0.5f) * c / V, Y = (y + 0.5f) * c / V, Z = (z + 0.5f) * c / V;
			int xi = (int)X, yi = (int)Y, zi = (int)Z;
			float fx = X - xi, fy = Y - yi, fz = Z - zi, r = 0;
			fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz);
			for (int k = 0; k < 8; k++) r += P[(((zi + (k >> 2)) % c) * c + (yi + (k >> 1 & 1)) % c) * c + (xi + (k & 1)) % c] * (k & 1 ? fx : 1 - fx) * (k >> 1 & 1 ? fy : 1 - fy) * (k >> 2 ? fz : 1 - fz);
			soft[(z * V + y) * V + x] += amp * r * 1.5f;
		}
		free(P);
	}
}
static inline float box(const float *f, float x, float y, float z) { // 1 = once round the box
	x = (x - floorf(x)) * V; y = (y - floorf(y)) * V; z = (z - floorf(z)) * V;
	int a = (int)x, b = (int)y, c = (int)z;
	float fx = x - a, fy = y - b, fz = z - c;
	a &= V - 1; b &= V - 1; c &= V - 1;
	int A = (a + 1) & (V - 1), B = ((b + 1) & (V - 1)) * V, C = ((c + 1) & (V - 1)) * V * V;
	b *= V; c *= V * V;
	return mix(mix(mix(f[c + b + a], f[c + b + A], fx), mix(f[c + B + a], f[c + B + A], fx), fy), mix(mix(f[C + b + a], f[C + b + A], fx), mix(f[C + B + a], f[C + B + A], fx), fy), fz);
}

// ---------------------------------------------------------------- the whirls
typedef struct { float c[3], a[3], r, w; } Whirl;
static Whirl W[64];
static int nw;
static void whirls(int n, float spread, float r, float turn) {
	for (int i = 0; i < n; i++) {
		Whirl *q = &W[nw++];
		float l = 0;
		for (int k = 0; k < 3; k++) { q->c[k] = (rnd() * 2 - 1) * spread; q->a[k] = rnd() * 2 - 1; l += q->a[k] * q->a[k]; }
		l = sqrtf(l) + 1e-4f;
		for (int k = 0; k < 3; k++) q->a[k] /= l;
		q->r = r * (0.75f + 0.5f * rnd()); q->w = turn * (0.6f + 0.8f * rnd()) * (rnd() < 0.5f ? -1 : 1);
	}
}
static inline void back(float *p, float t) {
	for (int i = 0; i < nw; i++) {
		const Whirl *q = &W[i];
		float x = p[0] - q->c[0], y = p[1] - q->c[1], z = p[2] - q->c[2];
		float s = 1 - (x * x + y * y + z * z) / (q->r * q->r);
		if (s <= 0) continue;
		float an = q->w * t * s * s, C = cosf(an), S = sinf(an);
		const float *a = q->a;
		float dt = (x * a[0] + y * a[1] + z * a[2]) * (1 - C);
		p[0] = q->c[0] + x * C + (a[1] * z - a[2] * y) * S + a[0] * dt;
		p[1] = q->c[1] + y * C + (a[2] * x - a[0] * z) * S + a[1] * dt;
		p[2] = q->c[2] + z * C + (a[0] * y - a[1] * x) * S + a[2] * dt;
	}
}

static int dust;
static float T, bite, thick; // 0..1 the age, how much the cracks eat away, how dense
static float density(float x, float y, float z) { // -1 .. 1 = the frame
	float r2 = x * x + y * y + z * z;
	if (r2 > 1.05f) return 0;
	float p[3] = {x, y, z};
	back(p, T);
	float s = box(soft, p[0] * 0.30f + 0.13f, p[1] * 0.30f + 0.41f, p[2] * 0.30f + 0.27f);
	float r = sqrtf(p[0] * p[0] * 1.06f + p[1] * p[1] * 0.96f + p[2] * p[2]) / (dust ? 0.78f + 0.50f * s : 0.78f + 0.34f * s);
	float b = smooth(1.04f, dust ? 0.10f : 0.46f, r);
	if (b <= 0) return 0;
	float c, q[3];
	for (int k = 0; k < 3; k++) q[k] = mix(p[k], k ? (k > 1 ? z : y) : x, 0.30f); // the small lumps are turned a little less than the big ones, else they smear
	if (dust) { // clouds in clouds and fine grain
		float h = box(soft, q[0] * 0.62f, q[1] * 0.62f + 0.3f, q[2] * 0.62f), k = box(soft, q[0] * 1.7f + 0.5f, q[1] * 1.7f, q[2] * 1.7f), l = box(cells, q[0] * 0.45f, q[1] * 0.45f + 0.7f, q[2] * 0.45f);
		c = clampf(0.36f + 0.52f * h + 0.34f * k + 0.34f * l, 0, 1);
	} else {
		float h = box(cells, q[0] * 0.27f + 0.2f, q[1] * 0.27f, q[2] * 0.27f + 0.6f), k = box(cells, q[0] * 0.74f, q[1] * 0.74f + 0.4f, q[2] * 0.74f), l = box(soft, q[0] * 1.3f, q[1] * 1.3f, q[2] * 1.3f + 0.2f);
		c = clampf(0.74f * h + 0.40f * k + 0.10f * l, 0, 1);
	}
	float cut = (1 - c) * bite;
	b = (b - cut) / (1 - cut);
	return b <= 0 ? 0 : clampf(b * 2.4f, 0, 1) * thick * smooth(1.05f, 0.90f, r2);
}

// ---------------------------------------------------------------- the camera: first the cloud goes into a grid, then all the rays only read
static int G = 200, H = 100; // cells of the cloud, of the light in it
static float *D, *L0, *L1, *L2;
static inline float at(const float *f, int n, float x, float y, float z) {
	x = clampf((x + 1) * 0.5f * n - 0.5f, 0, n - 1.01f); y = clampf((y + 1) * 0.5f * n - 0.5f, 0, n - 1.01f); z = clampf((z + 1) * 0.5f * n - 0.5f, 0, n - 1.01f);
	int a = (int)x, b = (int)y, c = (int)z;
	float fx = x - a, fy = y - b, fz = z - c;
	size_t r = n, l = (size_t)n * n;
	const float *q = f + c * l + b * r + a;
	return mix(mix(mix(q[0], q[1], fx), mix(q[r], q[r + 1], fx), fy), mix(mix(q[l], q[l + 1], fx), mix(q[l + r], q[l + r + 1], fx), fy), fz);
}
static void light(float *out, float lx, float ly, float lz, float sigma, float through) {
	float l = sqrtf(lx * lx + ly * ly + lz * lz), st = 0.032f;
	lx *= st / l; ly *= st / l; lz *= st / l;
	#pragma omp parallel for schedule(dynamic, 2)
	for (int z = 0; z < H; z++) for (int y = 0; y < H; y++) for (int x = 0; x < H; x++) {
		float s = 0, X = (x + 0.5f) / H * 2 - 1, Y = (y + 0.5f) / H * 2 - 1, Z = (z + 0.5f) / H * 2 - 1;
		for (int k = 0; k < 60; k++) {
			X += lx; Y += ly; Z += lz;
			if (X * X + Y * Y + Z * Z > 1.05f) break;
			s += D[((size_t)((Z + 1) * 0.5f * G) * G + (int)((Y + 1) * 0.5f * G)) * G + (int)((X + 1) * 0.5f * G)];
		}
		s *= st * sigma;
		out[(z * H + y) * H + x] = (1 - through) * expf(-s * 0.62f) + through * expf(-s * 0.13f); // the second one = light that bounced around inside
	}
}
static void shoot(float sigma, float *out) {
	#pragma omp parallel for schedule(dynamic, 2)
	for (int z = 0; z < G; z++) for (int y = 0; y < G; y++) for (int x = 0; x < G; x++) D[((size_t)z * G + y) * G + x] = density((x + 0.5f) / G * 2 - 1, (y + 0.5f) / G * 2 - 1, (z + 0.5f) / G * 2 - 1);
	light(L0, -0.60f, 0.72f, 0.50f, sigma, 0.22f); // the sky or the sun, above on the left
	light(L1, 0.12f, -1.0f, 0.40f, sigma, 0.16f); // the fire below
	light(L2, 0.05f, 0.60f, 1.0f, sigma, 0.40f); // a little from everywhere
	int S = SIZE * SUB;
	float st = 1.3f / G;
	float *big = calloc((size_t)S * S * 4, sizeof(float));
	#pragma omp parallel for schedule(dynamic, 4)
	for (int py = 0; py < S; py++) for (int px = 0; px < S; px++) {
		float X = (px + 0.5f) / S * 2 - 1, Y = 1 - (py + 0.5f) / S * 2, left = 1, c[3] = {0, 0, 0};
		float zz = 1.03f - X * X - Y * Y;
		if (zz <= 0) continue;
		zz = sqrtf(zz);
		for (float Z = zz; Z > -zz && left > 0.012f; Z -= st) {
			float d = at(D, G, X, Y, Z);
			if (d <= 0.001f) continue;
			float a = 1 - expf(-sigma * d * st), k = at(L0, H, X, Y, Z), f = at(L1, H, X, Y, Z), m = at(L2, H, X, Y, Z);
			if (dust) { float g = 0.66f * k + 0.36f * m; c[0] += left * a * g; c[1] += left * a * g; c[2] += left * a * g; }
			else {
				c[0] += left * a * (0.78f * f + 0.34f * k + 0.10f * m);
				c[1] += left * a * (0.50f * f + 0.50f * k + 0.12f * m);
				c[2] += left * a * (0.28f * f + 0.66f * k + 0.14f * m);
			}
			left *= 1 - a;
		}
		float *o = big + ((size_t)py * S + px) * 4;
		for (int j = 0; j < 3; j++) o[j] = c[j];
		o[3] = 1 - left;
	}
	for (int y = 0; y < SIZE; y++) for (int x = 0; x < SIZE; x++) {
		float c[4] = {0, 0, 0, 0};
		for (int k = 0; k < SUB * SUB; k++) for (int j = 0; j < 4; j++) c[j] += big[(((size_t)y * SUB + k / SUB) * S + x * SUB + k % SUB) * 4 + j] / (SUB * SUB);
		float *o = out + ((size_t)y * SIZE + x) * 4;
		for (int j = 0; j < 3; j++) o[j] = c[3] > 1e-4f ? c[j] / c[3] : 0;
		o[3] = c[3];
	}
	free(big);
}

int main(int argc, char **argv) {
	dust = argv[1][0] == 'd';
	if (argc > 3 && !strcmp(argv[3], "quick")) { SUB = 1; G = 96; H = 48; }
	rs = dust ? 90210 : 5511;
	fill();
	if (dust) { whirls(3, 0.35f, 1.10f, 1.0f); whirls(9, 0.62f, 0.62f, 1.3f); whirls(20, 0.72f, 0.34f, 1.6f); }
	else { whirls(3, 0.30f, 1.05f, 0.55f); whirls(8, 0.60f, 0.58f, 0.95f); whirls(16, 0.75f, 0.32f, 1.25f); }
	D = malloc(sizeof(float) * G * G * G); L0 = malloc(sizeof(float) * H * H * H); L1 = malloc(sizeof(float) * H * H * H); L2 = malloc(sizeof(float) * H * H * H);
	float *out = calloc((size_t)16 * SIZE * SIZE * 4, sizeof(float));
	for (int k = 0; k < 16; k++) {
		float u = k / 15.0f;
		T = dust ? 0.30f + 1.15f * powf(u, 0.8f) : 0.35f + 0.95f * u;
		bite = dust ? mix(0.46f, 0.975f, powf(u, 0.9f)) : mix(0.54f, 0.965f, powf(u, 1.6f));
		thick = dust ? mix(1.0f, 0.34f, u) : mix(1.0f, 0.42f, u * u);
		shoot(dust ? mix(9.0f, 6.0f, u) : mix(22.0f, 9.0f, u), out + (size_t)k * SIZE * SIZE * 4);
		fprintf(stderr, "%s frame %d\n", argv[1], k);
	}
	FILE *f = fopen(argv[2], "wb");
	fwrite(out, sizeof(float), (size_t)16 * SIZE * SIZE * 4, f);
	fclose(f);
	return 0;
}
