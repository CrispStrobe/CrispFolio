// The functions of CrispASR's interface that translate, for a library without speech.
// They behave as in crispasr_c_api.cpp.
#include <cstdlib>
#include <cstring>
#include <string>

#include "m2m100.h"
#include "t5_translate.h"

#define SHOWN extern "C" __attribute__((visibility("default")))

struct crispasr_session {
    m2m100_context* pairs = nullptr;
    t5_translate_context* madlad = nullptr;
};

SHOWN crispasr_session* crispasr_session_open_explicit(const char* model, const char* backend, int threads) {
    if (!model || !backend) return nullptr;
    auto* session = new crispasr_session;
    if (std::strcmp(backend, "madlad") == 0) {
        auto params = t5_translate_context_default_params();
        params.n_threads = threads;
        params.verbosity = 0;
        params.use_gpu = false;
        session->madlad = t5_translate_init_from_file(model, params);
    } else {
        auto params = m2m100_context_default_params();
        params.n_threads = threads;
        params.verbosity = 0;
        params.use_gpu = false;
        session->pairs = m2m100_init_from_file(model, params);
    }
    if (session->pairs || session->madlad) return session;
    delete session;
    return nullptr;
}

SHOWN int crispasr_session_set_beam_size(crispasr_session* session, int beams) {
    if (!session) return -1;
    if (session->pairs) m2m100_set_beam_size(session->pairs, beams);
    if (session->madlad) t5_translate_set_beam_size(session->madlad, beams);
    return 0;
}

SHOWN char* crispasr_session_translate_text(crispasr_session* session, const char* text, const char* from,
                                            const char* to, int limit) {
    if (!session || !text) return nullptr;
    const char* src = from ? from : "";
    const char* dst = to ? to : "";
    if (session->pairs) return m2m100_translate(session->pairs, text, src, dst, limit);
    if (!session->madlad) return nullptr;
    std::string given = text;
    const std::string tag = std::string("<2") + dst + ">";
    if (t5_has_token(session->madlad, tag.c_str())) given = tag + " " + given;
    return t5_translate(session->madlad, given.c_str(), limit > 0 ? limit : 200);
}

SHOWN void crispasr_session_translate_text_free(char* text) { std::free(text); }

SHOWN void crispasr_session_close(crispasr_session* session) {
    if (!session) return;
    if (session->pairs) m2m100_free(session->pairs);
    if (session->madlad) t5_translate_free(session->madlad);
    delete session;
}
