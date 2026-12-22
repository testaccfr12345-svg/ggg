// tiny z-buffer triangle rasterizer: positions in camera space (x right, y up, -z forward)
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define NEARZ 0.05f
typedef struct {float x,y,z;} V;
static void tri(float*zb,unsigned char*img,int W,int H,float f,float cx,float cy,V a,V b,V c,const float*col){
  float ax=cx+f*a.x/-a.z, ay=cy-f*a.y/-a.z, bx=cx+f*b.x/-b.z, by=cy-f*b.y/-b.z, gx=cx+f*c.x/-c.z, gy=cy-f*c.y/-c.z;
  float iza=1/-a.z, izb=1/-b.z, izc=1/-c.z;
  float area=(bx-ax)*(gy-ay)-(by-ay)*(gx-ax);
  if(fabsf(area)<1e-9f) return;
  int x0=(int)floorf(fminf(ax,fminf(bx,gx))), x1=(int)ceilf(fmaxf(ax,fmaxf(bx,gx)));
  int y0=(int)floorf(fminf(ay,fminf(by,gy))), y1=(int)ceilf(fmaxf(ay,fmaxf(by,gy)));
  if(x0<0)x0=0; if(y0<0)y0=0; if(x1>W-1)x1=W-1; if(y1>H-1)y1=H-1;
  float ia=1/area;
  for(int y=y0;y<=y1;y++){ float py=y+0.5f;
    for(int x=x0;x<=x1;x++){ float px=x+0.5f;
      float w0=((bx-px)*(gy-py)-(by-py)*(gx-px))*ia, w1=((gx-px)*(ay-py)-(gy-py)*(ax-px))*ia, w2=1-w0-w1;
      if(w0<0||w1<0||w2<0) continue;
      float iz=w0*iza+w1*izb+w2*izc; int k=y*W+x;
      if(iz>zb[k]){ zb[k]=iz; img[k*3]=(unsigned char)col[0]; img[k*3+1]=(unsigned char)col[1]; img[k*3+2]=(unsigned char)col[2]; }
    } }
}
// T: n triangles * 9 floats (camera space), C: n*3 colours 0-255 (already lit)
void raster(int n,const float*T,const float*C,float*zb,unsigned char*img,int W,int H,float f){
  float cx=W*0.5f, cy=H*0.5f;
  for(int i=0;i<n;i++){ const float*t=T+i*9; V p[3]={{t[0],t[1],t[2]},{t[3],t[4],t[5]},{t[6],t[7],t[8]}};
    int in=0; for(int k=0;k<3;k++) if(-p[k].z>NEARZ) in++;
    if(in==0) continue;
    if(in==3){ tri(zb,img,W,H,f,cx,cy,p[0],p[1],p[2],C+i*3); continue; }
    V q[4]; int m=0;
    for(int k=0;k<3;k++){ V a=p[k], b=p[(k+1)%3]; int ia=-a.z>NEARZ, ib=-b.z>NEARZ;
      if(ia) q[m++]=a;
      if(ia!=ib){ float u=(-NEARZ-a.z)/(b.z-a.z); V r={a.x+(b.x-a.x)*u,a.y+(b.y-a.y)*u,-NEARZ-1e-5f}; q[m++]=r; } }
    if(m>=3) tri(zb,img,W,H,f,cx,cy,q[0],q[1],q[2],C+i*3);
    if(m==4) tri(zb,img,W,H,f,cx,cy,q[0],q[2],q[3],C+i*3);
  }
}
