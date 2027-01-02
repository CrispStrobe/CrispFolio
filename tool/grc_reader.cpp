// Desktop bridge to the optional CrispASR Greek voice. The caller creates
// a private working directory and removes it immediately after playback.
#include "mms_grc.h"
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdlib>
#include <fstream>
#include <memory>
#include <string>

static void little(std::ostream &out, uint32_t value, int bytes = 4) {
    for (int i = 0; i < bytes; ++i) {
        out.put(static_cast<char>(value & 255));
        value >>= 8;
    }
}

int main() {
    std::ifstream request("speech.rsp", std::ios::binary);
    std::string path, text;
    if (!std::getline(request, path) || !std::getline(request, text) ||
        request.peek() != EOF || text.empty() || text.size() > 2048 ||
        path.find('\0') != std::string::npos || text.find('\0') != std::string::npos)
        return 2;
    std::unique_ptr<mms_grc_context, decltype(&mms_grc_free)> model(
        mms_grc_init_from_file(path.c_str()), mms_grc_free);
    if (!model) return 3;
    int count = 0;
    std::unique_ptr<float, decltype(&std::free)> pcm(
        mms_grc_synthesize(model.get(), text.c_str(), &count), std::free);
    if (!pcm || count <= 0 || count > MMS_GRC_SAMPLE_RATE * 300) return 4;
    std::ofstream out("speech.wav", std::ios::binary);
    out.write("RIFF", 4);
    little(out, 36 + 2 * count);
    out.write("WAVEfmt ", 8);
    little(out, 16);
    little(out, 1, 2);
    little(out, 1, 2);
    little(out, MMS_GRC_SAMPLE_RATE);
    little(out, 2 * MMS_GRC_SAMPLE_RATE);
    little(out, 2, 2);
    little(out, 16, 2);
    out.write("data", 4);
    little(out, 2 * count);
    for (int i = 0; i < count; ++i) {
        const float sample = pcm.get()[i];
        if (!std::isfinite(sample)) return 5;
        little(out, static_cast<uint16_t>(static_cast<int16_t>(
            std::lround(32767 * std::clamp(sample, -1.0f, 1.0f)))), 2);
    }
    out.close();
    return out ? 0 : 6;
}
