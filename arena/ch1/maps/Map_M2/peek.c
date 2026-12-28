// peek.c : a small picture of the map without an engine. Reads shapes and lamps from stdin (written by peek.py), writes raw RGB floats.
// Light as measured on the owner's phone (know/maps.md 8): colour x lamp x Brightness x (1 - (d/Range)^2)^2 x cosine, plus sky, moon and fog.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z; } V;
static V v(float x, float y, float z) { V r = { x, y, z }; return r; }
static V add(V a, V b) { return v(a.x + b.x, a.y + b.y, a.z + b.z); }
static V sub(V a, V b) { return v(a.x - b.x, a.y - b.y, a.z - b.z); }
static V mul(V a, float k) { return v(a.x * k, a.y * k, a.z * k); }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V norm(V a) { return mul(a, 1 / sqrtf(dot(a, a) + 1e-12f)); }
typedef struct { int kind; V c, h, ax, ay, az, col; float tr, glow; V lo, hi; int nosee; } S; // kind 0 box, 1 wedge (high edge at +az), 2 ellipsoid
typedef struct { V p, d, col; float b, r, cs; int shadow; } Lamp;
typedef struct { V lo, hi; int l, r, n, at; } Node;
static S *s; static int ns; static Lamp *lm; static int nl; static Node *nd; static int nn; static int *id;
static int axis; static int cmp(const void *a, const void *b) { S *p = s + *(int *)a, *q = s + *(int *)b; float x = axis == 0 ? p->c.x - q->c.x : axis == 1 ? p->c.y - q->c.y : p->c.z - q->c.z; return x < 0 ? -1 : x > 0; }
static int build(int at, int n) {
	int k = nn++; Node *q = nd + k; q->lo = v(1e9, 1e9, 1e9); q->hi = v(-1e9, -1e9, -1e9);
	for (int i = at; i < at + n; i++) { S *p = s + id[i]; q->lo = v(fminf(q->lo.x, p->lo.x), fminf(q->lo.y, p->lo.y), fminf(q->lo.z, p->lo.z)); q->hi = v(fmaxf(q->hi.x, p->hi.x), fmaxf(q->hi.y, p->hi.y), fmaxf(q->hi.z, p->hi.z)); }
	if (n <= 3) { q->n = n; q->at = at; return k; }
	V e = sub(q->hi, q->lo); axis = e.x > e.y ? (e.x > e.z ? 0 : 2) : (e.y > e.z ? 1 : 2); qsort(id + at, n, sizeof(int), cmp); q->n = 0; int l = build(at, n / 2), r = build(at + n / 2, n - n / 2); nd[k].l = l; nd[k].r = r; return k;
}
static int hit(S *p, V o, V d, float *t, V *n) {
	V q = sub(o, p->c), a = v(dot(q, p->ax), dot(q, p->ay), dot(q, p->az)), b = v(dot(d, p->ax), dot(d, p->ay), dot(d, p->az));
	if (p->kind == 2) { V A = v(a.x / p->h.x, a.y / p->h.y, a.z / p->h.z), B = v(b.x / p->h.x, b.y / p->h.y, b.z / p->h.z); float x = dot(B, B), y = dot(A, B), z = dot(A, A) - 1, w = y * y - x * z; if (w < 0) return 0; float u = (-y - sqrtf(w)) / x; if (u < 1e-3f || u >= *t) return 0; *t = u; V m = add(A, mul(B, u)); m = v(m.x / p->h.x, m.y / p->h.y, m.z / p->h.z); *n = norm(add(add(mul(p->ax, m.x), mul(p->ay, m.y)), mul(p->az, m.z))); return 1; }
	float lo = 1e-3f, hi = *t; V m = v(0, 0, 0); float A[3] = { a.x, a.y, a.z }, B[3] = { b.x, b.y, b.z }, H[3] = { p->h.x, p->h.y, p->h.z }; int face = -1; float sg = 0;
	for (int i = 0; i < 3; i++) { if (fabsf(B[i]) < 1e-9f) { if (fabsf(A[i]) > H[i]) return 0; continue; } float t0 = (-H[i] - A[i]) / B[i], t1 = (H[i] - A[i]) / B[i], g = -1; if (t0 > t1) { float x = t0; t0 = t1; t1 = x; g = 1; } if (t0 > lo) { lo = t0; face = i; sg = g; } if (t1 < hi) hi = t1; if (lo > hi) return 0; }
	V nn_ = v(0, 0, 0); if (face == 0) nn_ = mul(p->ax, sg); if (face == 1) nn_ = mul(p->ay, sg); if (face == 2) nn_ = mul(p->az, sg);
	if (p->kind == 1) { // y/h <= z/l : plane through the low edge at -z and the high edge at +z
		V pn = norm(v(0, H[2], -H[1])); float da = dot(pn, a), db = dot(pn, b); if (fabsf(db) < 1e-9f) { if (da > 0) return 0; } else { float u = -da / db; if (db > 0) { if (u < hi) hi = u; } else if (u > lo) { lo = u; face = 3; nn_ = add(mul(p->ay, pn.y), mul(p->az, pn.z)); } if (lo > hi) return 0; } }
	if (face < 0 || lo >= *t) return 0; (void)m; *t = lo; *n = nn_; return 1;
}
static int trace(V o, V d, float *t, V *n, int skip, int any) { // skip = shadows: thin and clear things do not count
	int st[64], k = 0, best = -1; st[k++] = 0; V inv = v(1 / (fabsf(d.x) < 1e-9f ? 1e-9f : d.x), 1 / (fabsf(d.y) < 1e-9f ? 1e-9f : d.y), 1 / (fabsf(d.z) < 1e-9f ? 1e-9f : d.z));
	while (k) { Node *q = nd + st[--k]; float a = (q->lo.x - o.x) * inv.x, b = (q->hi.x - o.x) * inv.x, lo = fminf(a, b), hi = fmaxf(a, b); a = (q->lo.y - o.y) * inv.y; b = (q->hi.y - o.y) * inv.y; lo = fmaxf(lo, fminf(a, b)); hi = fminf(hi, fmaxf(a, b)); a = (q->lo.z - o.z) * inv.z; b = (q->hi.z - o.z) * inv.z; lo = fmaxf(lo, fminf(a, b)); hi = fminf(hi, fmaxf(a, b));
		if (lo > hi || hi < 0 || lo > *t) continue; if (q->n) { for (int i = q->at; i < q->at + q->n; i++) { S *p = s + id[i]; if (skip && (p->tr > .3f || p->glow > 0)) continue; if (hit(p, o, d, t, n)) { best = id[i]; if (any) return best; } } } else { st[k++] = q->l; st[k++] = q->r; } }
	return best;
}
static unsigned rs = 1; static float rnd(void) { rs = rs * 1664525u + 1013904223u; return (rs >> 8) / 16777216.f; }
int main(void) {
	float W, H, fov, fogd, moonb; V eye, at, amb, out, fogc, moon, moonc, sky; int aa, sun; if (scanf("%f %f %f %d %d", &W, &H, &fov, &aa, &sun) != 5) return 1;
#define RV(q) if (scanf("%f %f %f", &(q).x, &(q).y, &(q).z) != 3) return 1
	RV(eye); RV(at); RV(amb); RV(out); RV(fogc); RV(moon); RV(moonc); RV(sky); if (scanf("%f %f", &fogd, &moonb) != 2) return 1; if (scanf("%d", &ns) != 1) return 1; s = calloc(ns, sizeof(S)); id = malloc(ns * sizeof(int)); nd = malloc(ns * 2 * sizeof(Node));
	for (int i = 0; i < ns; i++) { S *p = s + i; id[i] = i; if (scanf("%d", &p->kind) != 1) return 1; RV(p->c); RV(p->h); RV(p->ax); RV(p->ay); RV(p->az); RV(p->col); if (scanf("%f %f", &p->tr, &p->glow) != 2) return 1; V e = v(fabsf(p->ax.x) * p->h.x + fabsf(p->ay.x) * p->h.y + fabsf(p->az.x) * p->h.z, fabsf(p->ax.y) * p->h.x + fabsf(p->ay.y) * p->h.y + fabsf(p->az.y) * p->h.z, fabsf(p->ax.z) * p->h.x + fabsf(p->ay.z) * p->h.y + fabsf(p->az.z) * p->h.z); p->lo = sub(p->c, e); p->hi = add(p->c, e); }
	build(0, ns); if (scanf("%d", &nl) != 1) return 1; lm = calloc(nl + 1, sizeof(Lamp)); for (int i = 0; i < nl; i++) { Lamp *l = lm + i; RV(l->p); RV(l->d); RV(l->col); if (scanf("%f %f %f %d", &l->b, &l->r, &l->cs, &l->shadow) != 4) return 1; }
	V f = norm(sub(at, eye)), r = norm(v(-f.z, 0, f.x)), u = v(r.y * f.z - r.z * f.y, r.z * f.x - r.x * f.z, r.x * f.y - r.y * f.x); float k = tanf(fov * M_PI / 360); int w = W, h = H; float *img = calloc(w * h * 3, 4); moon = norm(moon);
	for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { V sum = v(0, 0, 0); rs = y * 7919u + x * 104729u + 7;
		for (int a = 0; a < aa * aa; a++) { float px = ((x + (a % aa + .5f) / aa) / W * 2 - 1) * k * W / H, py = (1 - (y + (a / aa + .5f) / aa) / H * 2) * k; V d = norm(add(f, add(mul(r, px), mul(u, py)))), o = eye, c = v(0, 0, 0); float left = 1, gone = 0;
			for (int step = 0; step < 6 && left > .02f; step++) { float t = 1e6; V n; int q = trace(o, d, &t, &n, 0, 0); if (q < 0) { float m = powf(fmaxf(0, d.y), .5f); c = add(c, mul(add(mul(fogc, 1 - m), mul(sky, m)), left)); left = 0; break; }
				S *p = s + q; V P = add(o, mul(d, t)); if (dot(n, d) > 0) n = mul(n, -1); V N = add(P, mul(n, .02f)), L = v(0, 0, 0);
				if (p->glow > 0) L = v(p->glow, p->glow, p->glow); else {
					float see = 0; for (int i = 0; i < 6; i++) { float e = rnd() * 6.2832f, z = .35f + .65f * rnd(), m = sqrtf(1 - z * z); V dir = v(m * cosf(e), z, m * sinf(e)); if (dot(dir, n) < 0) dir = add(dir, mul(n, -2 * dot(dir, n))); if (dir.y < 0.05f) continue; float tt = 400; V nn2; if (trace(N, dir, &tt, &nn2, 1, 1) < 0) see += 1 / 6.f; }
					float near = 0; for (int i = 0; i < 5; i++) { V dir = norm(v(rnd() * 2 - 1, rnd() * 2 - 1, rnd() * 2 - 1)); if (dot(dir, n) < 0) dir = mul(dir, -1); float tt = 4; V nn2; if (trace(N, dir, &tt, &nn2, 1, 0) >= 0) near += (1 - tt / 4) / 5; }
					L = mul(add(mul(amb, 1 - see), mul(out, see)), (1 - .75f * near) * (.8f + .2f * n.y));
					if (sun && dot(n, moon) > 0) { float tt = 900; V nn2; if (trace(N, moon, &tt, &nn2, 1, 1) < 0) L = add(L, mul(moonc, moonb * dot(n, moon))); }
					for (int i = 0; i < nl; i++) { V e = sub(lm[i].p, P); float dd = sqrtf(dot(e, e)); if (dd > lm[i].r) continue; e = mul(e, 1 / dd); float cs = dot(n, e); if (cs <= 0) continue; float g = 1; if (lm[i].cs > -.99f) { float a2 = -dot(e, lm[i].d); if (a2 < lm[i].cs) continue; g = fminf(1, (a2 - lm[i].cs) / (1 - lm[i].cs) * 4); } float tt = dd - .9f; V nn2; if (lm[i].shadow && trace(N, e, &tt, &nn2, 1, 1) >= 0) continue; float w1 = 1 - dd * dd / lm[i].r / lm[i].r; L = add(L, mul(lm[i].col, lm[i].b * w1 * w1 * cs * g)); } }
				gone += t; float fg = 1 - expf(-gone * fogd); V C = v(p->col.x * L.x, p->col.y * L.y, p->col.z * L.z); C = add(mul(C, 1 - fg), mul(fogc, fg)); float al = 1 - p->tr; c = add(c, mul(C, left * al)); left *= 1 - al; o = add(P, mul(d, .01f)); }
			sum = add(sum, c); }
		img[(y * w + x) * 3] = sum.x / aa / aa; img[(y * w + x) * 3 + 1] = sum.y / aa / aa; img[(y * w + x) * 3 + 2] = sum.z / aa / aa; }
	fwrite(img, 4, w * h * 3, stdout); return 0;
}
