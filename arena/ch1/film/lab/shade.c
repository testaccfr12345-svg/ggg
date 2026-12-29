// light for geo.py (the old shade.c is lost, this one follows the law written down in engine_light.py): flat light per triangle, hard box shadows
// lamp = 14 floats: kind (0 sun, 1 point, 2 spot), place 3, direction 3, colour 3, range, cos outside, cos inside, shadow. box = 15: middle 3, turn 9 (rows, columns are the axes), half size 3
#include <math.h>
static int hit(const float*b,const float*o,const float*d,float far){ // does the way from o along d (unit) meet the box before far
  float p[3]={b[0]-o[0],b[1]-o[1],b[2]-o[2]},t0=.02f,t1=far-.02f;
  for(int a=0;a<3;a++){
    float ux=b[3+a],uy=b[6+a],uz=b[9+a],e=ux*p[0]+uy*p[1]+uz*p[2],f=ux*d[0]+uy*d[1]+uz*d[2],h=b[12+a];
    if(fabsf(f)<1e-6f){ if(fabsf(e)>h) return 0; continue; }
    float x=(e-h)/f,y=(e+h)/f; if(x>y){float q=x;x=y;y=q;} if(x>t0)t0=x; if(y<t1)t1=y; if(t0>t1) return 0;
  }
  return 1;
}
void shade(int n,const float*M,const float*N,int nl,const float*L,int nb,const float*B,const float*amb,float*out){
  for(int i=0;i<n;i++){
    const float*m=M+3*i,*w=N+3*i; float*c=out+3*i; for(int k=0;k<3;k++)c[k]=amb[k]*(.75f+.25f*w[1]);
    float o[3]={m[0]+w[0]*.03f,m[1]+w[1]*.03f,m[2]+w[2]*.03f};
    for(int j=0;j<nl;j++){
      const float*l=L+14*j; float d[3],r=1e6f,k=1;
      if(l[0]<.5f){ d[0]=-l[4];d[1]=-l[5];d[2]=-l[6]; r=400; }
      else{ d[0]=l[1]-o[0];d[1]=l[2]-o[1];d[2]=l[3]-o[2]; r=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2]); if(r>=l[10]||r<1e-4f) continue; d[0]/=r;d[1]/=r;d[2]/=r;
        float q=r/l[10]; q=1-q*q; k=q*q*.35f/(.35f+.02f*r*r);
        if(l[0]>1.5f){ float a=-(d[0]*l[4]+d[1]*l[5]+d[2]*l[6]); if(a<=l[11]) continue; if(a<l[12]){ float s=(a-l[11])/(l[12]-l[11]); k*=s*s*(3-2*s);} } }
      float z=d[0]*w[0]+d[1]*w[1]+d[2]*w[2]; if(z<=0) continue; k*=z; if(k*(l[7]+l[8]+l[9])<1e-4f) continue;
      if(l[13]>.5f){ int s=0; for(int b=0;b<nb&&!s;b++) s=hit(B+15*b,o,d,r); if(s) continue; }
      c[0]+=k*l[7];c[1]+=k*l[8];c[2]+=k*l[9];
    }
  }
}
