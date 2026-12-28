/* fast.c: triangles on a pixel grid with depth, for look.py.  gcc -O3 -march=native -shared -fPIC -o fast.so fast.c -lm */
#include <math.h>
#include <stdint.h>
#include <stddef.h>
/* xy: 3 corners in pixels, iz: 1/depth of the corners (bigger = nearer), uv: picture places, al: number of the alpha picture of a triangle or -1.
   A[k] = alpha pictures (S x S bytes each). Out: id = triangle, b1 b2 = perspective right shares of corner 1 and 2, zb = 1/depth */
void raster(int W, int H, int n, const double *xy, const double *iz, const float *uv, const int32_t *al, const uint8_t *A, int S, int32_t *id, float *b1, float *b2, float *zb) {
  for (int t = 0; t < n; t++) {
    const double *p = xy + 6 * t, *z = iz + 3 * t; if (z[0] <= 0 || z[1] <= 0 || z[2] <= 0) continue;
    double x0 = p[0], y0 = p[1], x1 = p[2], y1 = p[3], x2 = p[4], y2 = p[5], den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2); if (fabs(den) < 1e-10) continue;
    int i0 = (int)floor(fmin(x0, fmin(x1, x2)) - .5), i1 = (int)ceil(fmax(x0, fmax(x1, x2)) + .5), j0 = (int)floor(fmin(y0, fmin(y1, y2)) - .5), j1 = (int)ceil(fmax(y0, fmax(y1, y2)) + .5);
    if (i0 < 0) i0 = 0; if (j0 < 0) j0 = 0; if (i1 > W - 1) i1 = W - 1; if (j1 > H - 1) j1 = H - 1;
    for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) {
      double X = i + .5, Y = j + .5, l0 = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / den, l1 = ((y2 - y0) * (X - x2) + (x0 - x2) * (Y - y2)) / den, l2 = 1 - l0 - l1;
      if (l0 < -1e-7 || l1 < -1e-7 || l2 < -1e-7) continue;
      double w = l0 * z[0] + l1 * z[1] + l2 * z[2]; int k = j * W + i; if (w <= zb[k]) continue;
      float q1 = (float)(l1 * z[1] / w), q2 = (float)(l2 * z[2] / w);
      if (al[t] >= 0) { const float *c = uv + 6 * t; float q0 = 1 - q1 - q2, u = q0 * c[0] + q1 * c[2] + q2 * c[4], v = q0 * c[1] + q1 * c[3] + q2 * c[5]; int a = ((int)floorf((u - floorf(u)) * S)) % S, b = ((int)floorf((v - floorf(v)) * S)) % S; if (A[(size_t)al[t] * S * S + (size_t)b * S + a] < 110) continue; }
      zb[k] = (float)w; id[k] = t; b1[k] = q1; b2[k] = q2;
    }
  }
}

/* ---------------------------------------------------------------- baking: pixels of the picture, rays, noise */
#include <stdlib.h>
#include <string.h>
/* picture places -> which triangle covers which pixel. Two rounds: exact, then `grow` pixels over the rim into empty ones */
void cover(int S, int n, const float *uv, double grow, int32_t *id, float *b1, float *b2) {
  for (int round = 0; round < 2; round++) for (int t = 0; t < n; t++) {
    const float *c = uv + 6 * t; double x0 = c[0] * S, y0 = c[1] * S, x1 = c[2] * S, y1 = c[3] * S, x2 = c[4] * S, y2 = c[5] * S, den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2); if (fabs(den) < 1e-9) continue;
    double g = round ? grow : 0; int i0 = (int)floor(fmin(x0, fmin(x1, x2)) - g - .5), i1 = (int)ceil(fmax(x0, fmax(x1, x2)) + g + .5), j0 = (int)floor(fmin(y0, fmin(y1, y2)) - g - .5), j1 = (int)ceil(fmax(y0, fmax(y1, y2)) + g + .5);
    if (i0 < 0) i0 = 0; if (j0 < 0) j0 = 0; if (i1 > S - 1) i1 = S - 1; if (j1 > S - 1) j1 = S - 1;
    double h0 = fabs(den) / fmax(hypot(x1 - x2, y1 - y2), 1e-9), h1 = fabs(den) / fmax(hypot(x0 - x2, y0 - y2), 1e-9), h2 = fabs(den) / fmax(hypot(x0 - x1, y0 - y1), 1e-9);
    for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) {
      int k = j * S + i; if (id[k] >= 0) continue; double X = i + .5, Y = j + .5, l0 = ((y1 - y2) * (X - x2) + (x2 - x1) * (Y - y2)) / den, l1 = ((y2 - y0) * (X - x2) + (x0 - x2) * (Y - y2)) / den, l2 = 1 - l0 - l1;
      if (l0 * h0 < -g - 1e-6 || l1 * h1 < -g - 1e-6 || l2 * h2 < -g - 1e-6) continue;
      if (round) { l0 = fmax(l0, 0); l1 = fmax(l1, 0); l2 = fmax(l2, 0); double s = l0 + l1 + l2; l1 /= s; l2 /= s; }
      id[k] = t; b1[k] = (float)l1; b2[k] = (float)l2;
    }
  }
}
typedef struct { float lo[3], hi[3]; int a, b; } Node; /* leaf: a = first triangle, b = -count */
typedef struct { int n; float *t; Node *nd; int used; } Tree;
static void grow_(float *lo, float *hi, const float *p) { for (int k = 0; k < 3; k++) { if (p[k] < lo[k]) lo[k] = p[k]; if (p[k] > hi[k]) hi[k] = p[k]; } }
static int build(Tree *T, int a, int n) {
  int me = T->used++; Node *q = T->nd + me; for (int k = 0; k < 3; k++) { q->lo[k] = 1e30f; q->hi[k] = -1e30f; }
  float cl[3] = {1e30f, 1e30f, 1e30f}, ch[3] = {-1e30f, -1e30f, -1e30f};
  for (int i = a; i < a + n; i++) { float *t = T->t + 9 * i, c[3]; for (int v = 0; v < 3; v++) grow_(q->lo, q->hi, t + 3 * v); for (int k = 0; k < 3; k++) c[k] = (t[k] + t[3 + k] + t[6 + k]) / 3; grow_(cl, ch, c); }
  for (int k = 0; k < 3; k++) { q->lo[k] -= 1e-5f; q->hi[k] += 1e-5f; }
  if (n <= 4) { q->a = a; q->b = -n; return me; }
  int ax = 0; if (ch[1] - cl[1] > ch[ax] - cl[ax]) ax = 1; if (ch[2] - cl[2] > ch[ax] - cl[ax]) ax = 2; float mid = (cl[ax] + ch[ax]) / 2; int i = a, j = a + n - 1;
  while (i <= j) { float *t = T->t + 9 * i; if ((t[ax] + t[3 + ax] + t[6 + ax]) / 3 < mid) i++; else { float *u = T->t + 9 * j, m[9]; memcpy(m, t, 36); memcpy(t, u, 36); memcpy(u, m, 36); j--; } }
  int k = i - a; if (k == 0 || k == n) k = n / 2; int l = build(T, a, k), r = build(T, a + k, n - k); T->nd[me].a = l; T->nd[me].b = r; return me;
}
void *tree(int n, const float *t) { Tree *T = malloc(sizeof(Tree)); T->n = n; T->t = malloc(36 * (size_t)(n + 1)); memcpy(T->t, t, 36 * (size_t)n); T->nd = malloc(sizeof(Node) * (size_t)(2 * n + 2)); T->used = 0; if (n) build(T, 0, n); return T; }
void fell(void *p) { Tree *T = p; free(T->t); free(T->nd); free(T); }
static int hit(const Tree *T, const float *o, const float *d, float far) {
  if (!T->n) return 0; float iv[3]; for (int k = 0; k < 3; k++) iv[k] = 1.f / (fabsf(d[k]) < 1e-9f ? 1e-9f : d[k]); int st[64], s = 0; st[s++] = 0;
  while (s) {
    const Node *q = T->nd + st[--s]; float a = 0, b = far; for (int k = 0; k < 3; k++) { float x = (q->lo[k] - o[k]) * iv[k], y = (q->hi[k] - o[k]) * iv[k]; if (x > y) { float m = x; x = y; y = m; } if (x > a) a = x; if (y < b) b = y; } if (a > b) continue;
    if (q->b >= 0) { st[s++] = q->a; st[s++] = q->b; continue; }
    for (int i = q->a; i < q->a - q->b; i++) {
      const float *t = T->t + 9 * i; float e1[3], e2[3], p[3], v[3], w[3]; for (int k = 0; k < 3; k++) { e1[k] = t[3 + k] - t[k]; e2[k] = t[6 + k] - t[k]; v[k] = o[k] - t[k]; }
      p[0] = d[1] * e2[2] - d[2] * e2[1]; p[1] = d[2] * e2[0] - d[0] * e2[2]; p[2] = d[0] * e2[1] - d[1] * e2[0]; float det = e1[0] * p[0] + e1[1] * p[1] + e1[2] * p[2]; if (fabsf(det) < 1e-12f) continue; float f = 1 / det, u = f * (v[0] * p[0] + v[1] * p[1] + v[2] * p[2]); if (u < 0 || u > 1) continue;
      w[0] = v[1] * e1[2] - v[2] * e1[1]; w[1] = v[2] * e1[0] - v[0] * e1[2]; w[2] = v[0] * e1[1] - v[1] * e1[0]; float g = f * (d[0] * w[0] + d[1] * w[1] + d[2] * w[2]); if (g < 0 || u + g > 1) continue; float h = f * (e2[0] * w[0] + e2[1] * w[1] + e2[2] * w[2]); if (h > 0 && h < far) return 1;
    }
  }
  return 0;
}
static inline float rnd(uint32_t *s) { *s = *s * 1664525u + 1013904223u; return (float)(*s >> 8) / 16777216.f; }
static void frame3(const float *n, float *a, float *b) { float s = n[2] >= 0 ? 1.f : -1.f, k = -1.f / (s + n[2]), m = n[0] * n[1] * k; a[0] = 1 + s * n[0] * n[0] * k; a[1] = s * m; a[2] = -s * n[0]; b[0] = m; b[1] = s + n[1] * n[1] * k; b[2] = -n[1]; }
/* corner shadow: share of rays (cosine) that meet nothing within R. low = height of the floor or -1e9 */
void corner(void *T, int m, const float *P, const float *N, const float *R, int rays, float low, float *out) {
#pragma omp parallel for schedule(dynamic, 2048) num_threads(2)
  for (int i = 0; i < m; i++) {
    const float *n = N + 3 * i; float a[3], b[3], o[3]; frame3(n, a, b); for (int k = 0; k < 3; k++) o[k] = P[3 * i + k] + n[k] * .004f; uint32_t s = (uint32_t)i * 2654435761u + 12345u; int free_ = 0; float t0 = rnd(&s) * 6.2831853f;
    for (int r = 0; r < rays; r++) { float u = (r + rnd(&s)) / rays, t = t0 + 2.39996323f * r, q = sqrtf(u), x = q * cosf(t), y = q * sinf(t), z = sqrtf(1 - u), d[3]; for (int k = 0; k < 3; k++) d[k] = a[k] * x + b[k] * y + n[k] * z; if (low > -1e8f && d[1] < 0 && (o[1] - low) / -d[1] < R[i]) continue; if (!hit(T, o, d, R[i])) free_++; }
    out[i] = (float)free_ / rays;
  }
}
/* worn edges: steps to the side on the surface; where there is no ground under the foot, an outer edge is near. share of missing ground, 0..1 */
void rim(void *T, int m, const float *P, const float *N, const float *w, int steps, float *out) {
#pragma omp parallel for schedule(dynamic, 2048) num_threads(2)
  for (int i = 0; i < m; i++) {
    const float *n = N + 3 * i; float a[3], b[3], d[3] = {-n[0], -n[1], -n[2]}; frame3(n, a, b); uint32_t s = (uint32_t)i * 2246822519u + 777u; int gone = 0; float t0 = rnd(&s) * 6.2831853f, up = .35f * w[i];
    for (int r = 0; r < steps; r++) { float t = t0 + 6.2831853f * r / steps, l = w[i] * (.45f + .75f * rnd(&s)), o[3]; for (int k = 0; k < 3; k++) o[k] = P[3 * i + k] + (a[k] * cosf(t) + b[k] * sinf(t)) * l + n[k] * up; if (!hit(T, o, d, up + l * .40f)) gone++; }
    out[i] = (float)gone / steps;
  }
}
/* can anybody see this point? q = (points, normals); D = directions. seen, share of free rays that go up or level */
void visible(void *T, int m, const float *P, const float *N, int nd, const float *D, float low, float *seen, float *up) {
#pragma omp parallel for schedule(dynamic, 256) num_threads(2)
  for (int i = 0; i < m; i++) {
    const float *n = N + 3 * i; float o[3]; for (int k = 0; k < 3; k++) o[k] = P[3 * i + k] + n[k] * .004f; int s = 0, u = 0, t = 0;
    for (int r = 0; r < nd; r++) { const float *d = D + 3 * r; if (d[0] * n[0] + d[1] * n[1] + d[2] * n[2] < .08f) continue; int lv = d[1] > -.25f; t += lv; if (d[1] < 0 && low > -1e8f && (o[1] - low) / -d[1] < 14) continue; if (!hit(T, o, d, 60)) { s++; u += lv; } }
    seen[i] = (float)s; up[i] = t ? (float)u / t : 0;
  }
}
static inline uint32_t mix_(uint32_t x) { x ^= x >> 16; x *= 0x7feb352du; x ^= x >> 15; x *= 0x846ca68bu; x ^= x >> 16; return x; }
static inline float gr(uint32_t h, float x, float y, float z) { h &= 15; float u = h < 8 ? x : y, v = h < 4 ? y : (h == 12 || h == 14 ? x : z); return ((h & 1) ? -u : u) + ((h & 2) ? -v : v); }
static float grad3(float x, float y, float z) {
  int X = (int)floorf(x), Y = (int)floorf(y), Z = (int)floorf(z); x -= X; y -= Y; z -= Z; float u = x * x * x * (x * (x * 6 - 15) + 10), v = y * y * y * (y * (y * 6 - 15) + 10), w = z * z * z * (z * (z * 6 - 15) + 10), r = 0;
  for (int c = 0; c < 8; c++) { int a = c & 1, b = c >> 1 & 1, e = c >> 2; r += (a ? u : 1 - u) * (b ? v : 1 - v) * (e ? w : 1 - w) * gr(mix_((uint32_t)(X + a) * 73856093u ^ (uint32_t)(Y + b) * 19349663u ^ (uint32_t)(Z + e) * 83492791u), x - a, y - b, z - e); } return r;
}
/* clouds, 0..1, middle .5 */
void clouds(int m, const float *P, float fx, float fy, float fz, float ox, float oy, float oz, int oct, float *out) {
#pragma omp parallel for num_threads(2)
  for (int i = 0; i < m; i++) { float x = P[3 * i] * fx + ox, y = P[3 * i + 1] * fy + oy, z = P[3 * i + 2] * fz + oz, a = 1, s = 0, t = 0; for (int o = 0; o < oct; o++) { s += a * grad3(x, y, z); t += a; a *= .5f; x = x * 2.01f + 5.3f; y = y * 2.01f + 1.7f; z = z * 2.01f + 9.1f; } s = .5f + .5f * s / t * 1.0f; out[i] = s < 0 ? 0 : s > 1 ? 1 : s; }
}

/* soft picture sampling that repeats, v counts from above. A = one picture S x S x ch */
void bilinear(int m, const float *u, const float *v, const float *A, int S, int ch, float *out) {
  for (int i = 0; i < m; i++) { float x = (u[i] - floorf(u[i])) * S - .5f, y = (v[i] - floorf(v[i])) * S - .5f; int a = (int)floorf(x), b = (int)floorf(y); float fx = x - a, fy = y - b; a = (a + S) % S; b = (b + S) % S; int c = (a + 1) % S, d = (b + 1) % S; const float *p = A + (size_t)(b * S + a) * ch, *q = A + (size_t)(b * S + c) * ch, *r = A + (size_t)(d * S + a) * ch, *s = A + (size_t)(d * S + c) * ch; for (int k = 0; k < ch; k++) out[i * ch + k] = (p[k] * (1 - fx) + q[k] * fx) * (1 - fy) + (r[k] * (1 - fx) + s[k] * fx) * fy; }
}
/* rectangles into a square, big ones first: maximal free rectangles, best short side. wh in the order of placing, out = x y turned. 0 = does not fit */
int fitrects(int n, const double *wh, double S, double *out) {
  typedef struct { double x, y, w, h; } R; int cap = 4096, f = 1; R *F = malloc(sizeof(R) * cap), *G = malloc(sizeof(R) * cap * 5); F[0] = (R){0, 0, S, S}; int ok = 1;
  for (int i = 0; i < n && ok; i++) {
    double bs = 1e30, bl = 1e30; int bi = -1, bt = 0;
    for (int t = 0; t < 2; t++) { double w = t ? wh[2 * i + 1] : wh[2 * i], h = t ? wh[2 * i] : wh[2 * i + 1]; for (int k = 0; k < f; k++) if (F[k].w >= w && F[k].h >= h) { double a = F[k].w - w, b = F[k].h - h, s = a < b ? a : b, l = a < b ? b : a; if (s < bs - 1e-9 || (s < bs + 1e-9 && l < bl)) { bs = s; bl = l; bi = k; bt = t; } } }
    if (bi < 0) { ok = 0; break; }
    double w = bt ? wh[2 * i + 1] : wh[2 * i], h = bt ? wh[2 * i] : wh[2 * i + 1], x = F[bi].x, y = F[bi].y; out[3 * i] = x; out[3 * i + 1] = y; out[3 * i + 2] = bt; int g = 0;
    for (int k = 0; k < f; k++) { R q = F[k]; if (!(q.x < x + w && q.x + q.w > x && q.y < y + h && q.y + q.h > y)) { G[g++] = q; continue; }
      R c[4] = {{q.x, q.y, x - q.x, q.h}, {x + w, q.y, q.x + q.w - x - w, q.h}, {q.x, q.y, q.w, y - q.y}, {q.x, y + h, q.w, q.y + q.h - y - h}}; for (int j = 0; j < 4; j++) if (c[j].w > 6 && c[j].h > 6) G[g++] = c[j]; }
    f = 0; for (int a = 0; a < g; a++) { int in = 0; for (int b = 0; b < g && !in; b++) if (a != b && G[a].x >= G[b].x - 1e-9 && G[a].y >= G[b].y - 1e-9 && G[a].x + G[a].w <= G[b].x + G[b].w + 1e-9 && G[a].y + G[a].h <= G[b].y + G[b].h + 1e-9) { int same = G[a].x == G[b].x && G[a].y == G[b].y && G[a].w == G[b].w && G[a].h == G[b].h; if (!same || b < a) in = 1; } if (!in && f < cap) F[f++] = G[a]; }
  }
  free(F); free(G); return ok;
}
