// see.c: draws a map without the engine. Triangles with pictures into a buffer of places, normals and colours, then light for every pixel: sky, sun and lamps with hard shadows of boxes.
// gcc -O3 -march=native -ffast-math -shared -fPIC -o see.so see.c -lm
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z, u, v; } P;
typedef struct { int w, h; const unsigned char *px; } Tex;
static float dotf(const float *a, const float *b) { return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]; }

// tri: n x 15 (3 corners x,y,z,u,v), info: n x 8 (picture or -1, r, g, b, alpha of the thing, flags 1 neon 2 both sides 4 picture has holes 8 plate behind glass, unused, unused)
// cam: eye 3, right 3, up 3, forward 3, focal length in pixels. gb: W*H*10: depth, place 3, normal 3, colour 3; neon = colour over 2
void draw(int n, const float *tri, const float *info, int nt, const int *tw, const int *th, const unsigned char **tp, const float *cam, int W, int H, float *gb) {
  const float *E = cam, *R = cam + 3, *U = cam + 6, *F = cam + 9; float foc = cam[12];
  for (int pass = 0; pass < 2; pass++) for (int i = 0; i < n; i++) {
    const float *t = tri + 15*i, *q = info + 8*i; int fl = (int)q[5]; int soft = q[4] < 0.97f || (fl & 4);
    if (soft != pass) continue;
    float w[3][3], c[3][3], N[3]; int in = 0;
    for (int k = 0; k < 3; k++) { for (int a = 0; a < 3; a++) w[k][a] = t[5*k+a]; float d[3] = { w[k][0]-E[0], w[k][1]-E[1], w[k][2]-E[2] }; c[k][0] = dotf(d,R); c[k][1] = dotf(d,U); c[k][2] = dotf(d,F); if (c[k][2] > 0.06f) in++; }
    if (!in) continue;
    float a[3], b[3]; for (int k = 0; k < 3; k++) { a[k] = w[1][k]-w[0][k]; b[k] = w[2][k]-w[0][k]; }
    N[0] = a[1]*b[2]-a[2]*b[1]; N[1] = a[2]*b[0]-a[0]*b[2]; N[2] = a[0]*b[1]-a[1]*b[0]; float l = sqrtf(dotf(N,N)); if (l < 1e-9f) continue; for (int k = 0; k < 3; k++) N[k] /= l;
    float e[3] = { E[0]-w[0][0], E[1]-w[0][1], E[2]-w[0][2] }; if (dotf(N,e) <= 0) { if (!(fl & 2)) continue; for (int k = 0; k < 3; k++) N[k] = -N[k]; }
    P p[4]; int m = 0;
    for (int k = 0; k < 3; k++) { int j = (k+1)%3; P A = { c[k][0],c[k][1],c[k][2],t[5*k+3],t[5*k+4] }, B = { c[j][0],c[j][1],c[j][2],t[5*j+3],t[5*j+4] }; int ia = A.z > 0.06f, ib = B.z > 0.06f;
      if (ia) p[m++] = A; if (ia != ib) { float s = (0.06f-A.z)/(B.z-A.z); P C = { A.x+(B.x-A.x)*s, A.y+(B.y-A.y)*s, 0.0601f, A.u+(B.u-A.u)*s, A.v+(B.v-A.v)*s }; p[m++] = C; } }
    int ti = (int)q[0];
    for (int f = 1; f + 1 < m; f++) {
      P *v[3] = { &p[0], &p[f], &p[f+1] }; float sx[3], sy[3], iz[3];
      for (int k = 0; k < 3; k++) { iz[k] = 1/v[k]->z; sx[k] = W*.5f + v[k]->x*iz[k]*foc; sy[k] = H*.5f - v[k]->y*iz[k]*foc; }
      float area = (sx[1]-sx[0])*(sy[2]-sy[0])-(sy[1]-sy[0])*(sx[2]-sx[0]); if (fabsf(area) < 1e-6f) continue; float ia = 1/area;
      int x0 = (int)floorf(fminf(sx[0],fminf(sx[1],sx[2]))), x1 = (int)ceilf(fmaxf(sx[0],fmaxf(sx[1],sx[2]))), y0 = (int)floorf(fminf(sy[0],fminf(sy[1],sy[2]))), y1 = (int)ceilf(fmaxf(sy[0],fmaxf(sy[1],sy[2])));
      if (x0 < 0) x0 = 0; if (y0 < 0) y0 = 0; if (x1 > W-1) x1 = W-1; if (y1 > H-1) y1 = H-1;
      for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
        float X = x+.5f, Y = y+.5f, w0 = ((sx[1]-X)*(sy[2]-Y)-(sy[1]-Y)*(sx[2]-X))*ia, w1 = ((sx[2]-X)*(sy[0]-Y)-(sy[2]-Y)*(sx[0]-X))*ia, w2 = 1-w0-w1;
        if (w0 < -1e-5f || w1 < -1e-5f || w2 < -1e-5f) continue;
        float z = 1/(w0*iz[0]+w1*iz[1]+w2*iz[2]); float *o = gb + 10*(y*W+x); if (z >= o[0]) continue;
        float al = q[4], col[3] = { q[1], q[2], q[3] };
        if (ti >= 0) { float uu = (w0*v[0]->u*iz[0]+w1*v[1]->u*iz[1]+w2*v[2]->u*iz[2])*z, vv = (w0*v[0]->v*iz[0]+w1*v[1]->v*iz[1]+w2*v[2]->v*iz[2])*z; uu -= floorf(uu); vv -= floorf(vv);
          const unsigned char *s = tp[ti] + 4*(((int)(vv*(th[ti]-1)))*tw[ti] + (int)(uu*(tw[ti]-1))); for (int k = 0; k < 3; k++) { float g = s[k]/255.f; col[k] *= g*g; } al *= s[3]/255.f; }
        if (al < 0.03f) continue;
        if (fl & 1) for (int k = 0; k < 3; k++) col[k] += 2;
        float cx = v[0]->x*w0*iz[0]+v[1]->x*w1*iz[1]+v[2]->x*w2*iz[2], cy = v[0]->y*w0*iz[0]+v[1]->y*w1*iz[1]+v[2]->y*w2*iz[2]; cx *= z; cy *= z;
        if (al > 0.6f || !soft) { o[0] = z; for (int k = 0; k < 3; k++) { o[1+k] = E[k]+R[k]*cx+U[k]*cy+F[k]*z; o[4+k] = N[k]; } }
        if (soft && !(fl & 1)) for (int k = 0; k < 3; k++) o[7+k] = o[7+k] >= 2 ? o[7+k] : o[7+k]*(1-al)+col[k]*al; else for (int k = 0; k < 3; k++) o[7+k] = col[k];
      }
    }
  }
}
static int hit(const float *b, const float *o, const float *d, float far) { // box: x0 x1 y0 y1 z0 z1
  float t0 = 0.03f, t1 = far; for (int a = 0; a < 3; a++) { if (fabsf(d[a]) < 1e-7f) { if (o[a] < b[2*a] || o[a] > b[2*a+1]) return 0; continue; } float x = (b[2*a]-o[a])/d[a], y = (b[2*a+1]-o[a])/d[a]; if (x > y) { float q = x; x = y; y = q; } if (x > t0) t0 = x; if (y < t1) t1 = y; if (t0 >= t1) return 0; } return 1; }
// sun: direction to it 3, colour 3. sky: colour 3. lamps: n x 13 (place 3, colour 3, range, cos of half the angle or -2, aim 3, shadow 0/1, unused). rooms: n x 7 (box, share of the sky light that gets in)
void light(int W, int H, const float *gb, const float *sun, const float *sky, int nl, const float *L, int nb, const float *B, int nr, const float *RM, const float *fog, unsigned char *out) {
  for (int i = 0; i < W*H; i++) {
    const float *g = gb + 10*i; float c[3];
    if (g[0] > 1e8f) { float y = 1.f-(float)(i/W)/H; for (int k = 0; k < 3; k++) c[k] = fog[k]*(0.75f+0.5f*y); }
    else if (g[7] >= 2) for (int k = 0; k < 3; k++) c[k] = (g[7+k]-2)*1.15f;
    else {
      const float *p = g+1, *n = g+4; float share = 1, li[3], o[3] = { p[0]+n[0]*.04f, p[1]+n[1]*.04f, p[2]+n[2]*.04f };
      for (int r = 0; r < nr; r++) { const float *m = RM+7*r; if (o[0] > m[0] && o[0] < m[1] && o[1] > m[2] && o[1] < m[3] && o[2] > m[4] && o[2] < m[5]) { share = m[6]; break; } }
      for (int k = 0; k < 3; k++) li[k] = sky[k]*share*(0.72f+0.28f*n[1]);
      float z = dotf(n, sun); if (z > 0 && sun[3]+sun[4]+sun[5] > 0.01f) { int s = 0; for (int b = 0; b < nb && !s; b++) s = hit(B+6*b, o, sun, 300); if (!s) for (int k = 0; k < 3; k++) li[k] += sun[3+k]*z; }
      for (int j = 0; j < nl; j++) { const float *l = L+13*j; float d[3] = { l[0]-o[0], l[1]-o[1], l[2]-o[2] }, r = sqrtf(dotf(d,d)); if (r >= l[6] || r < 1e-3f) continue; for (int k = 0; k < 3; k++) d[k] /= r;
        float zz = dotf(n,d); if (zz <= 0) continue; float q = 1-(r/l[6])*(r/l[6]), k0 = q*q*zz; if (l[7] > -1.5f) { float a = -(d[0]*l[8]+d[1]*l[9]+d[2]*l[10]); if (a < l[7]) continue; float s = (a-l[7])/0.18f; if (s < 1) k0 *= s; }
        if (l[11] > .5f) { int s = 0; for (int b = 0; b < nb && !s; b++) s = hit(B+6*b, o, d, r-0.05f); if (s) continue; }
        for (int k = 0; k < 3; k++) li[k] += k0*l[3+k]; }
      float f = (g[0]-40)/420; f = f < 0 ? 0 : f > .6f ? .6f : f; for (int k = 0; k < 3; k++) c[k] = g[7+k]*li[k]*(1-f)+fog[k]*f;
    }
    for (int k = 0; k < 3; k++) { float v = c[k]; v = v/(1+v*0.35f); v = powf(v < 0 ? 0 : v, 1/2.2f); out[3*i+k] = (unsigned char)(255*(v > 1 ? 1 : v)); }
  }
}
