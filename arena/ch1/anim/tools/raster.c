// raster.c: draws triangles into a picture with a depth buffer. draw.py builds it with gcc the first time
#include <math.h>
#include <string.h>
// v: n*9 floats (camera space x right, y up, z forward), c: n*3 colour 0..1 already lit, f: focal length in pixels
void tris(int n, const float *v, const float *c, float f, int W, int H, float *rgb, float *depth) {
  for (int i = 0; i < n; i++) {
    const float *p = v + i * 9;
    float X[3], Y[3], Z[3];
    int skip = 0;
    for (int k = 0; k < 3; k++) {
      Z[k] = p[k * 3 + 2];
      if (Z[k] < 0.1f) { skip = 1; break; }
      X[k] = W * 0.5f + f * p[k * 3] / Z[k];
      Y[k] = H * 0.5f - f * p[k * 3 + 1] / Z[k];
    }
    if (skip) continue;
    float a = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
    if (fabsf(a) < 1e-6f) continue;
    int x0 = (int)floorf(fminf(X[0], fminf(X[1], X[2]))), x1 = (int)ceilf(fmaxf(X[0], fmaxf(X[1], X[2])));
    int y0 = (int)floorf(fminf(Y[0], fminf(Y[1], Y[2]))), y1 = (int)ceilf(fmaxf(Y[0], fmaxf(Y[1], Y[2])));
    if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > W - 1) x1 = W - 1; if (y1 > H - 1) y1 = H - 1;
    float ia = 1 / a, z0 = 1 / Z[0], z1 = 1 / Z[1], z2 = 1 / Z[2];
    for (int y = y0; y <= y1; y++)
      for (int x = x0; x <= x1; x++) {
        float px = x + 0.5f, py = y + 0.5f;
        float w1 = ((px - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (py - Y[0])) * ia;
        float w2 = ((X[1] - X[0]) * (py - Y[0]) - (px - X[0]) * (Y[1] - Y[0])) * ia;
        float w0 = 1 - w1 - w2;
        if (w0 < -1e-4f || w1 < -1e-4f || w2 < -1e-4f) continue;
        float iz = w0 * z0 + w1 * z1 + w2 * z2;
        float *d = depth + y * W + x;
        if (iz > *d) {
          *d = iz;
          memcpy(rgb + (y * W + x) * 3, c + i * 3, 12);
        }
      }
  }
}
