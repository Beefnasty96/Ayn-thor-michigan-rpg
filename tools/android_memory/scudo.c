/* What Android's memory manager (scudo, Android 13) would say to a program on Linux: every size of memory block has 256 MB, a full one sends its
   blocks to the next size up, and when no size is left the program ends ("Scudo OOM: The process has exhausted 256M for size class ...").
   cc -O2 -shared -fPIC -o scudo.so scudo.c -lpthread; LD_PRELOAD=./scudo.so program. See check.sh. */
#define _GNU_SOURCE
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <errno.h>
#include <pthread.h>
extern void*__libc_malloc(size_t);extern void __libc_free(void*);
static const size_t C[]={32,48,64,80,96,112,144,176,192,224,288,352,448,592,800,1104,1648,2096,2576,3120,4112,4624,7120,8720,11664,14224,16400,18448,23056,29456,33296,65552,98320,131088,163856,196624,229392,262160};
#define N 38
#define LIM (261888L*1024)
typedef struct{uint32_t off;int16_t k;uint16_t magic;size_t size;}H; /* 16 bytes, just before the block, as scudo's own */
static long live[N],peak[N],spill[N],died,sum,sumpeak;static pthread_mutex_t m=PTHREAD_MUTEX_INITIALIZER;
static void report(const char*w){char b[4096];int n=sprintf(b,"[scudo] %s: together %ld MB (now %ld); at most",w,sumpeak>>20,sum>>20),f=0;for(int i=0;i<N;i++){f+=spill[i]>0;if(peak[i]*(long)C[i]>200L<<20)n+=sprintf(b+n," %zu:%ld%s",C[i],peak[i]*(long)C[i]>>20,spill[i]?"!":"");}n+=sprintf(b+n," MB; %d sizes full\n",f);fwrite(b,1,n,stderr);}
static void*al(size_t s,size_t a){size_t need=s+16+(a>16?a:0);int k=-1;
 if(need<=C[N-1]){pthread_mutex_lock(&m);for(int i=0;i<N;i++)if(C[i]>=need){if((live[i]+1)*(long)C[i]>LIM){spill[i]++;continue;}k=i;break;}
  int d=0;if(k>=0){if(++live[k]>peak[k])peak[k]=live[k];sum+=C[k];if(sum>sumpeak)sumpeak=sum;}else d=!died++;pthread_mutex_unlock(&m);
  if(d)report("ANDROID WOULD END THE GAME HERE");}
 char*p=__libc_malloc(need);if(!p){errno=ENOMEM;return 0;}
 uintptr_t q=(uintptr_t)p+16;if(a>16)q=(q+a-1)&~(a-1);H*h=(H*)q-1;h->off=q-(uintptr_t)p;h->k=k;h->magic=0x5cd0;h->size=s;return(void*)q;}
void*malloc(size_t s){return al(s,16);}
void free(void*q){if(!q)return;H*h=(H*)q-1;if(h->magic!=0x5cd0){__libc_free(q);return;}h->magic=0;if(h->k>=0){pthread_mutex_lock(&m);live[h->k]--;sum-=C[h->k];pthread_mutex_unlock(&m);}__libc_free((char*)q-h->off);}
void*calloc(size_t a,size_t b){size_t s;if(__builtin_mul_overflow(a,b,&s))return 0;void*p=al(s,16);if(p)memset(p,0,s);return p;}
void*realloc(void*q,size_t s){if(!q)return malloc(s);if(!s){free(q);return 0;}size_t o=((H*)q-1)->size;void*p=malloc(s);if(!p)return 0;memcpy(p,q,o<s?o:s);free(q);return p;}
void*memalign(size_t a,size_t s){return al(s,a);}
void*aligned_alloc(size_t a,size_t s){return al(s,a);}
int posix_memalign(void**r,size_t a,size_t s){*r=al(s,a);return *r?0:ENOMEM;}
size_t malloc_usable_size(void*q){return q?((H*)q-1)->size:0;}
__attribute__((destructor))static void end(void){report("end");}
#include <unistd.h>
static void*watch(void*x){long was=0,sp=0;for(;;){usleep(500000);long f=0;for(int i=0;i<N;i++)f+=spill[i]>0;if(sumpeak>was+(60L<<20)||f>sp){was=sumpeak;sp=f;report("so far");}}}
__attribute__((constructor))static void st(void){pthread_t t;pthread_create(&t,0,watch,0);}
