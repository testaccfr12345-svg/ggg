#include <math.h>
static inline float S(const float*f,long nx,long ny,long nz,float x,float y,float z,float*lo,float*hi){
 if(x<0)x=0;if(y<0)y=0;if(z<0)z=0;if(x>nx-1.001f)x=nx-1.001f;if(y>ny-1.001f)y=ny-1.001f;if(z>nz-1.001f)z=nz-1.001f;
 long i=(long)x,j=(long)y,k=(long)z;float a=x-i,b=y-j,c=z-k;long p=(k*ny+j)*nx+i;float v[8]={f[p],f[p+1],f[p+nx],f[p+nx+1],f[p+nx*ny],f[p+nx*ny+1],f[p+nx*ny+nx],f[p+nx*ny+nx+1]};
 if(lo){float l=v[0],h=v[0];for(int q=1;q<8;q++){if(v[q]<l)l=v[q];if(v[q]>h)h=v[q];}*lo=l;*hi=h;}
 return (1-c)*((1-b)*((1-a)*v[0]+a*v[1])+b*((1-a)*v[2]+a*v[3]))+c*((1-b)*((1-a)*v[4]+a*v[5])+b*((1-a)*v[6]+a*v[7]));}
void advect(const float*f,const float*u,const float*v,const float*w,float dt,float*o,float*tmp,int sharp,long nx,long ny,long nz){
 #pragma omp parallel for schedule(static)
 for(long k=0;k<nz;k++)for(long j=0;j<ny;j++)for(long i=0;i<nx;i++){long p=(k*ny+j)*nx+i;tmp[p]=S(f,nx,ny,nz,i-dt*u[p],j-dt*v[p],k-dt*w[p],0,0);}
 if(!sharp){
  #pragma omp parallel for schedule(static)
  for(long p=0;p<nx*ny*nz;p++)o[p]=tmp[p];return;}
 #pragma omp parallel for schedule(static)
 for(long k=0;k<nz;k++)for(long j=0;j<ny;j++)for(long i=0;i<nx;i++){long p=(k*ny+j)*nx+i;float lo,hi;S(f,nx,ny,nz,i-dt*u[p],j-dt*v[p],k-dt*w[p],&lo,&hi);float b=S(tmp,nx,ny,nz,i+dt*u[p],j+dt*v[p],k+dt*w[p],0,0);float r=tmp[p]+0.5f*(f[p]-b);if(r<lo)r=lo;if(r>hi)r=hi;o[p]=r;}
}
