#include "ggml.h"
#include "ggml-cpu.h"
#include "ggml-backend.h"
#include <chrono>
#include <cstdio>
#include <cstring>
#include <vector>
#include <algorithm>
#include <cstdlib>
int main(int argc,char**argv){
  int nth=argc>1?atoi(argv[1]):1;
  auto cpu=ggml_backend_cpu_init(); ggml_backend_cpu_set_n_threads(cpu,nth); ggml_log_set([](ggml_log_level,const char*,void*){},nullptr);
  auto dev=ggml_backend_get_device(cpu); auto f=(ggml_backend_dev_get_extra_bufts_t)ggml_backend_reg_get_proc_address(ggml_backend_dev_backend_reg(dev),"ggml_backend_dev_get_extra_bufts");
  for(auto**b=f(dev);*b;b++) for(auto ty:{GGML_TYPE_Q8_0,GGML_TYPE_Q4_K,GGML_TYPE_Q4_0,GGML_TYPE_IQ4_NL}) for(int K:{768,3072}) for(int T:{16,64}){
    int N=K==768?3072:768;
    auto wc=ggml_init({ggml_tensor_overhead()*2,nullptr,true}); auto w=ggml_new_tensor_2d(wc,ty,K,N); auto wb=ggml_backend_alloc_ctx_tensors_from_buft(wc,*b);
    std::vector<float> x(K*N); for(size_t i=0;i<x.size();i++) x[i]=((i*7919)%2001)/1000.f-1; std::vector<char> q(ggml_nbytes(w)); ggml_quantize_chunk(ty,x.data(),q.data(),0,N,K,nullptr); ggml_backend_tensor_set(w,q.data(),0,q.size());
    auto c=ggml_init({1u<<20,nullptr,true}); auto in=ggml_new_tensor_2d(c,GGML_TYPE_F32,K,T); auto y=ggml_mul_mat(c,w,in); auto g=ggml_new_graph(c); ggml_build_forward_expand(g,y); auto cb=ggml_backend_alloc_ctx_tensors(c,cpu); ggml_backend_tensor_set(in,x.data(),0,ggml_nbytes(in));
    std::vector<double> t; for(int i=0;i<40;i++){auto s=std::chrono::steady_clock::now(); ggml_backend_graph_compute(cpu,g); t.push_back(std::chrono::duration<double>(std::chrono::steady_clock::now()-s).count());}
    std::sort(t.begin(),t.end()); printf("%s %s K%d N%d T%d: %.0f GMAC/s\n",ggml_backend_buft_name(*b),ggml_type_name(ty),K,N,T,(double)K*N*T/t[10]/1e9);
    ggml_backend_buffer_free(cb);ggml_free(c);ggml_backend_buffer_free(wb);ggml_free(wc);
  }}
