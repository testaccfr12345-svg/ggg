/* small helpers for paint.py and look.py: triangles on a pixel grid, 3D noise, picture sampling. gcc -O3 -shared -fPIC -o fast.so fast.c -lm */
#include <math.h>
#include <stdint.h>

/* xy: x y of 3 corners per triangle in pixels, iz: 1/depth of the corners (or 0,0,0 with flat = 1).
   id = triangle number or -1, b1 b2 = share of corner 1 and 2 (perspective right), zb = biggest 1/depth */
void raster(int W, int H, int n, const double *xy, const double *iz, int flat, double grow, int32_t *id, float *b1, float *b2, float *zb) {
  for (int t = 0; t < n; t++) {
    const double *p = xy + 6 * t, *z = iz + 3 * t;
    double x0 = p[0], y0 = p[1], x1 = p[2], y1 = p[3], x2 = p[4], y2 = p[5];
    double den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2);
    if (fabs(den) < 1e-12) continue;
    double ax = fmin(x0, fmin(x1, x2)), bx = fmax(x0, fmax(x1, x2)), ay = fmin(y0, fmin(y1, y2)), by = fmax(y0, fmax(y1, y2));
    int i0 = (int)floor(ax - grow), i1 = (int)ceil(bx + grow), j0 = (int)floor(ay - grow), j1 = (int)ceil(by + grow);
    if (i0 < 0) i0 = 0; if (j0 < 0) j0 = 0; if (i1 > W - 1) i1 = W - 1; if (j1 > H - 1) j1 = H - 1;
    double e = 1e-9 + grow * fmax(bx - ax, by - ay) / fabs(den);
    for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) {
      double X = i + .5, Y = j + .5;
      double l0 = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / den, l1 = ((y2 - y0) * (X - x2) + (x0 - x2) * (Y - y2)) / den, l2 = 1 - l0 - l1;
      if (l0 < -e || l1 < -e || l2 < -e) continue;
      int k = j * W + i;
      if (flat) { if (id[k] >= 0) continue; id[k] = t; b1[k] = (float)l1; b2[k] = (float)l2; continue; }
      double w = l0 * z[0] + l1 * z[1] + l2 * z[2];
      if (w <= zb[k]) continue;
      zb[k] = (float)w; id[k] = t; b1[k] = (float)(l1 * z[1] / w); b2[k] = (float)(l2 * z[2] / w);
    }
  }
}

static inline uint32_t mixh(uint32_t x) { x ^= x >> 16; x *= 0x7feb352du; x ^= x >> 15; x *= 0x846ca68bu; x ^= x >> 16; return x; }
static inline uint32_t cell(int x, int y, int z, uint32_t s) { return mixh((uint32_t)x * 73856093u ^ (uint32_t)y * 19349663u ^ (uint32_t)z * 83492791u ^ s * 2654435761u); }
static inline float grad(uint32_t h, float x, float y, float z) {
  h &= 15; float u = h < 8 ? x : y, v = h < 4 ? y : (h == 12 || h == 14 ? x : z);
  return ((h & 1) ? -u : u) + ((h & 2) ? -v : v);
}
static float perlin(float x, float y, float z, uint32_t s) {
  int X = (int)floorf(x), Y = (int)floorf(y), Z = (int)floorf(z);
  x -= X; y -= Y; z -= Z;
  float u = x * x * x * (x * (x * 6 - 15) + 10), v = y * y * y * (y * (y * 6 - 15) + 10), w = z * z * z * (z * (z * 6 - 15) + 10), r[8];
  for (int i = 0; i < 8; i++) { int a = i & 1, b = i >> 1 & 1, c = i >> 2; r[i] = grad(cell(X + a, Y + b, Z + c, s), x - a, y - b, z - c); }
#define L(t, a, b) ((a) + (t) * ((b) - (a)))
  return L(w, L(v, L(u, r[0], r[1]), L(u, r[2], r[3])), L(v, L(u, r[4], r[5]), L(u, r[6], r[7])));
}
/* sum of octaves, about -1..1 */
void fbm(int n, const float *p, float fx, float fy, float fz, int oct, float gain, uint32_t seed, float *out) {
  #pragma omp parallel for schedule(dynamic, 8192) num_threads(2) if (n > 20000)
  for (int i = 0; i < n; i++) {
    float x = p[3 * i] * fx, y = p[3 * i + 1] * fy, z = p[3 * i + 2] * fz, a = 1, s = 0, t = 0;
    for (int o = 0; o < oct; o++) { s += a * perlin(x + 13.7f * o, y - 7.3f * o, z + 3.1f * o, seed + o); t += a; a *= gain; x *= 2.03f; y *= 2.03f; z *= 2.03f; }
    out[i] = s / t;
  }
}
/* distance to the nearest and second nearest random point, and a random number of the nearest cell */
void worley(int n, const float *p, float fx, float fy, float fz, uint32_t seed, float *d1, float *d2, float *r) {
  #pragma omp parallel for schedule(dynamic, 8192) num_threads(2) if (n > 20000)
  for (int i = 0; i < n; i++) {
    float x = p[3 * i] * fx, y = p[3 * i + 1] * fy, z = p[3 * i + 2] * fz; int X = (int)floorf(x), Y = (int)floorf(y), Z = (int)floorf(z);
    float a = 9, b = 9; uint32_t c = 0;
    for (int k = -1; k < 2; k++) for (int j = -1; j < 2; j++) for (int q = -1; q < 2; q++) {
      uint32_t h = cell(X + q, Y + j, Z + k, seed), h2 = mixh(h + 77), h3 = mixh(h + 991);
      float dx = X + q + (h & 0xffff) / 65535.f - x, dy = Y + j + (h2 & 0xffff) / 65535.f - y, dz = Z + k + (h3 & 0xffff) / 65535.f - z, d = dx * dx + dy * dy + dz * dz;
      if (d < a) { b = a; a = d; c = h; } else if (d < b) b = d;
    }
    d1[i] = sqrtf(a); d2[i] = sqrtf(b); r[i] = (mixh(c + 5) & 0xffff) / 65535.f;
  }
}
/* bilinear, repeats. u v in pictures (1 = whole picture), v up */
void sample(int n, const float *u, const float *v, const float *img, int H, int W, int ch, float *out) {
  #pragma omp parallel for schedule(dynamic, 8192) num_threads(2) if (n > 20000)
  for (int i = 0; i < n; i++) {
    float x = u[i] - floorf(u[i]), y = 1.f - (v[i] - floorf(v[i])); x = x * W - .5f; y = y * H - .5f;
    int x0 = (int)floorf(x), y0 = (int)floorf(y); float fx = x - x0, fy = y - y0; int x1 = (x0 + 1 + W) % W, y1 = (y0 + 1 + H) % H; x0 = (x0 + W) % W; y0 = (y0 + H) % H;
    for (int c = 0; c < ch; c++) {
      float a = img[(y0 * W + x0) * ch + c], b = img[(y0 * W + x1) * ch + c], d = img[(y1 * W + x0) * ch + c], e = img[(y1 * W + x1) * ch + c];
      out[i * ch + c] = (a + (b - a) * fx) * (1 - fy) + (d + (e - d) * fx) * fy;
    }
  }
}

/* ---- soft shadow: short rays into the half sphere, two results: far (up to R) and near (up to r) ---- */
#include <stdlib.h>
typedef struct { float lo[3], hi[3]; int a, n; } Node;
static Node *nd; static int nn; static int *ord; static const float *TR; static float *cen;
static int cmpax; static int cmp(const void *p, const void *q) { float a = cen[3 * *(const int *)p + cmpax], b = cen[3 * *(const int *)q + cmpax]; return a < b ? -1 : a > b; }
static int build(int s, int e) {
  int me = nn++; Node *N = &nd[me]; float cl[3], ch[3];
  for (int k = 0; k < 3; k++) { N->lo[k] = cl[k] = 1e30f; N->hi[k] = ch[k] = -1e30f; }
  for (int i = s; i < e; i++) for (int k = 0; k < 3; k++) {
    for (int c = 0; c < 3; c++) { float v = TR[9 * ord[i] + 3 * c + k]; if (v < N->lo[k]) N->lo[k] = v; if (v > N->hi[k]) N->hi[k] = v; }
    float v = cen[3 * ord[i] + k]; if (v < cl[k]) cl[k] = v; if (v > ch[k]) ch[k] = v; }
  if (e - s <= 4) { N->a = s; N->n = e - s; return me; }
  int ax = 0; for (int k = 1; k < 3; k++) if (ch[k] - cl[k] > ch[ax] - cl[ax]) ax = k;
  cmpax = ax; qsort(ord + s, e - s, sizeof(int), cmp); int m = (s + e) / 2; N->n = 0; build(s, m); int r = build(m, e); nd[me].a = r; return me;
}
static float hit(const float *o, const float *d, float best) {
  float inv[3]; for (int k = 0; k < 3; k++) inv[k] = 1.f / (fabsf(d[k]) < 1e-9f ? 1e-9f : d[k]);
  int st[64], sp = 0; st[sp++] = 0;
  while (sp) {
    int i = st[--sp]; const Node *N = &nd[i]; float a = 0, b = best;
    for (int k = 0; k < 3; k++) { float t0 = (N->lo[k] - o[k]) * inv[k], t1 = (N->hi[k] - o[k]) * inv[k]; if (t0 > t1) { float t = t0; t0 = t1; t1 = t; } if (t0 > a) a = t0; if (t1 < b) b = t1; }
    if (a > b) continue;
    if (!N->n) { st[sp++] = N->a; st[sp++] = i + 1; continue; }
    for (int j = 0; j < N->n; j++) {
      const float *t = TR + 9 * ord[N->a + j]; float e1[3], e2[3], p[3], s[3], q[3];
      for (int k = 0; k < 3; k++) { e1[k] = t[3 + k] - t[k]; e2[k] = t[6 + k] - t[k]; s[k] = o[k] - t[k]; }
      p[0] = d[1] * e2[2] - d[2] * e2[1]; p[1] = d[2] * e2[0] - d[0] * e2[2]; p[2] = d[0] * e2[1] - d[1] * e2[0];
      float det = e1[0] * p[0] + e1[1] * p[1] + e1[2] * p[2]; if (fabsf(det) < 1e-12f) continue; det = 1 / det;
      float u = (s[0] * p[0] + s[1] * p[1] + s[2] * p[2]) * det; if (u < 0 || u > 1) continue;
      q[0] = s[1] * e1[2] - s[2] * e1[1]; q[1] = s[2] * e1[0] - s[0] * e1[2]; q[2] = s[0] * e1[1] - s[1] * e1[0];
      float v = (d[0] * q[0] + d[1] * q[1] + d[2] * q[2]) * det; if (v < 0 || u + v > 1) continue;
      float h = (e2[0] * q[0] + e2[1] * q[1] + e2[2] * q[2]) * det; if (h > 1e-4f && h < best) best = h; }
  }
  return best;
}
void shadow(int nt, const float *tri, int np, const float *P, const float *N, int rays, float R, float r, float *far_, float *near_) {
  TR = tri; ord = malloc(nt * sizeof(int)); cen = malloc(nt * 3 * sizeof(float)); nd = malloc((2 * nt + 2) * sizeof(Node)); nn = 0;
  for (int i = 0; i < nt; i++) { ord[i] = i; for (int k = 0; k < 3; k++) cen[3 * i + k] = (tri[9 * i + k] + tri[9 * i + 3 + k] + tri[9 * i + 6 + k]) / 3; }
  build(0, nt);
#pragma omp parallel for schedule(dynamic, 2048) num_threads(2)
  for (int i = 0; i < np; i++) {
    const float *n = N + 3 * i; float t[3], b[3], o[3], s = n[2] >= 0 ? 1 : -1, a = -1 / (s + n[2]), c = n[0] * n[1] * a, A = 0, B = 0;
    t[0] = 1 + s * n[0] * n[0] * a; t[1] = s * c; t[2] = -s * n[0]; b[0] = c; b[1] = s + n[1] * n[1] * a; b[2] = -n[1];
    for (int k = 0; k < 3; k++) o[k] = P[3 * i + k] + n[k] * .004f;
    uint32_t h = mixh(i * 7919u + 3); float r1 = (h & 0xffff) / 65536.f, r2 = (h >> 16) / 65536.f;
    for (int j = 0; j < rays; j++) {
      float u = (j + r1) / rays, v = j * .61803399f + r2; v = 6.2831853f * (v - floorf(v)); float q = sqrtf(u), z = sqrtf(1 - u), d[3];
      for (int k = 0; k < 3; k++) d[k] = (t[k] * cosf(v) + b[k] * sinf(v)) * q + n[k] * z;
      float e = hit(o, d, R); if (e < R) { float w = 1 - e / R; A += sqrtf(w); if (e < r) B += 1 - .5f * e / r; } }
    far_[i] = 1 - A / rays; near_[i] = 1 - B / rays; }
  free(ord); free(cen); free(nd);
}
/* nearest border line of its own smooth patch for every pixel: s0..s1 = the lines of patch g. d = distance, k = number of the line */
void border(int np, const float *P, const int32_t *g, const int32_t *first, const float *seg, float *d, int32_t *w, float *d2, int32_t *w2) {
#pragma omp parallel for schedule(dynamic, 4096) num_threads(2)
  for (int i = 0; i < np; i++) {
    float a = 1e9f, b = 1e9f; int A = -1, B = -1; const float *p = P + 3 * i;
    for (int j = first[g[i]]; j < first[g[i] + 1]; j++) {
      const float *s = seg + 6 * j; float v[3], q[3], vv = 0, vq = 0, e = 0;
      for (int k = 0; k < 3; k++) { v[k] = s[3 + k] - s[k]; q[k] = p[k] - s[k]; vv += v[k] * v[k]; vq += v[k] * q[k]; }
      float t = vq / (vv > 1e-12f ? vv : 1e-12f); t = t < 0 ? 0 : t > 1 ? 1 : t;
      for (int k = 0; k < 3; k++) { float x = q[k] - t * v[k]; e += x * x; }
      if (e < a) { b = a; B = A; a = e; A = j; } else if (e < b) { b = e; B = j; } }
    d[i] = sqrtf(a); w[i] = A; d2[i] = sqrtf(b); w2[i] = B; }
}

/* ---- packing: first free place (row by row) for a piece on a square of S x S pixels. Rows are bit fields of 64. occ: S rows of W words, piece: h rows of W words (left aligned) ---- */
int place_piece(int S, uint64_t *occ, int w, int h, const uint64_t *m, int *ox, int *oy, int put) {
  int W = (S + 63) / 64, mw = (w + 63) / 64;
  if (w > S || h > S) return 0;
  for (int y = 0; y + h <= S; y++) for (int x = 0; x + w <= S; x++) {
    int a = x >> 6, b = x & 63, ok = 1;
    for (int r = 0; r < h && ok; r++) { /* rows from the outside in: hits are found early */
      int q = (r & 1) ? h - 1 - (r >> 1) : (r >> 1); const uint64_t *p = m + (size_t)q * W; uint64_t *o = occ + (size_t)(y + q) * W + a, c = 0;
      for (int i = 0; i <= mw && a + i < W; i++) { uint64_t v = i < mw ? p[i] : 0, s = b ? (v << b) | c : v; c = b ? v >> (64 - b) : 0; if (o[i] & s) { ok = 0; break; } }
    }
    if (!ok) continue;
    *ox = x; *oy = y;
    if (put) for (int r = 0; r < h; r++) { const uint64_t *p = m + (size_t)r * W; uint64_t *o = occ + (size_t)(y + r) * W + a, c = 0; for (int i = 0; i <= mw && a + i < W; i++) { uint64_t v = i < mw ? p[i] : 0, s = b ? (v << b) | c : v; c = b ? v >> (64 - b) : 0; o[i] |= s; } }
    return 1;
  }
  return 0;
}
