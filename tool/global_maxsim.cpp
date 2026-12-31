// CPU reference for CrispEmbed's ggml fork. Inputs are unit float32 rows.
// Cache a graph per tile shape for the duration of a call.
#include <ggml.h>
#include <ggml-cpu.h>
#include <algorithm>
#include <cstring>
#include <map>
#include <memory>
#include <vector>

struct Tile {
    ggml_context *ctx;
    ggml_cgraph *graph;
    ggml_tensor *a, *b, *left, *right;
    Tile(int n, int m, int d) {
        size_t bytes = 4*1024*1024 + sizeof(float)*(size_t(n+m)*d + 4*size_t(n)*m);
        ctx = ggml_init({bytes, nullptr, false});
        a = ggml_new_tensor_2d(ctx, GGML_TYPE_F32, d, n);
        b = ggml_new_tensor_2d(ctx, GGML_TYPE_F32, d, m);
        auto scores = ggml_mul_mat(ctx, a, b);
        right = ggml_pool_1d(ctx, scores, GGML_OP_POOL_MAX, n, n, 0);
        auto transposed = ggml_cont(ctx, ggml_transpose(ctx, scores));
        left = ggml_pool_1d(ctx, transposed, GGML_OP_POOL_MAX, m, m, 0);
        graph = ggml_new_graph(ctx);
        ggml_build_forward_expand(graph, left);
        ggml_build_forward_expand(graph, right);
    }
    ~Tile() { ggml_free(ctx); }
};

extern "C" double balanced_maxsim(const float *x, const float *y, int n, int m, int d, int size) {
    if (!x || !y || n <= 0 || m <= 0 || d <= 0 || size <= 0) return -2;
    std::map<std::pair<int,int>, std::unique_ptr<Tile>> cache;
    std::vector<float> l(n, -2), r(m, -2);
    for (int i=0; i<n; i+=size) for (int j=0; j<m; j+=size) {
        int u = std::min(n-i, size), v = std::min(m-j, size);
        auto &t = cache[{u,v}];
        if (!t) t = std::make_unique<Tile>(u,v,d);
        std::memcpy(t->a->data, x+size_t(i)*d, ggml_nbytes(t->a));
        std::memcpy(t->b->data, y+size_t(j)*d, ggml_nbytes(t->b));
        if (ggml_graph_compute_with_ctx(t->ctx, t->graph, 1) != GGML_STATUS_SUCCESS) return -2;
        for (int k=0;k<u;k++) l[i+k]=std::max(l[i+k], ggml_get_data_f32(t->left)[k]);
        for (int k=0;k<v;k++) r[j+k]=std::max(r[j+k], ggml_get_data_f32(t->right)[k]);
    }
    double s=0;
    for (auto z:l) s+=z/n;
    for (auto z:r) s+=z/m;
    return s/2;
}
