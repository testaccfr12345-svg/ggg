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
