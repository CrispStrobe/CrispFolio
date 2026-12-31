// Read one unprefixed UTF-8 window per line. Emit native float32 rows.
#include "crispembed.h"
#include <chrono>
#include <cstdio>
#include <iostream>
#include <string>

int main(int argc, char **argv) {
    if (argc != 3) return 1;
    auto ctx = crispembed_init(argv[1], 2);
    if (!ctx) return 2;
    std::string text;
    int dim = 0, count = 0;
    auto start = std::chrono::steady_clock::now();
    while (std::getline(std::cin, text)) {
        auto vec = crispembed_encode(ctx, (argv[2] + text).c_str(), &dim);
        if (!vec || dim <= 0 || fwrite(vec, sizeof(float), dim, stdout) != size_t(dim)) return 3;
        ++count;
    }
    const auto elapsed = std::chrono::duration<double>(std::chrono::steady_clock::now()-start);
    fprintf(stderr, "%d x %d in %.4f seconds\n", count, dim, elapsed.count());
    crispembed_free(ctx);
}
