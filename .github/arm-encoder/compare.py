"""Speed and distance to F32 of CRISPEMBED_ENCODER_REPACK=0 and =1.

compare.py LIBRARY MODEL_DIR: every arm runs in its own process, alternating.
"""
import json
import os
import statistics
import subprocess
import sys
import time

BASE = [
    "query: how do vowel points work in Hebrew manuscripts",
    "passage: In the beginning God created the heaven and the earth.",
    "passage: Ἐν ἀρχῇ ἦν ὁ λόγος, καὶ ὁ λόγος ἦν πρὸς τὸν θεόν, καὶ θεὸς ἦν ὁ λόγος.",
    "passage: Arma virumque cano, Troiae qui primus ab oris Italiam fato profugus Laviniaque venit litora.",
    "passage: בראשית ברא אלהים את השמים ואת הארץ",
    "query: Wie liest man eine kritische Ausgabe?",
    "passage: Der Apparat verzeichnet die Lesarten der Handschriften, die vom gedruckten Text abweichen.",
    "passage: الحمد لله رب العالمين الرحمن الرحيم",
    "passage: 子曰:學而時習之,不亦說乎?有朋自遠方來,不亦樂乎?",
    "query: difference between a witness and an edition",
    "passage: Les manuscrits les plus anciens ne sont pas toujours les meilleurs témoins du texte.",
    "passage: Μῆνιν ἄειδε, θεά, Πηληϊάδεω Ἀχιλῆος οὐλομένην, ἣ μυρί᾽ Ἀχαιοῖς ἄλγε᾽ ἔθηκε.",
]
TEXTS = BASE + ["passage: " + " ".join(t.split(": ", 1)[1] for t in BASE[i : i + 4]) for i in range(8)]

if len(sys.argv) == 5:
    from crispembed import CrispEmbed

    library, model, threads = sys.argv[1:4]
    m = CrispEmbed(model, n_threads=int(threads), lib_path=library)
    for t in TEXTS[:4]:
        m.encode(t)
    start = time.perf_counter()
    for _ in range(int(sys.argv[4])):
        out = [[float(x) for x in m.encode(t)] for t in TEXTS]
    print(json.dumps([1000 * (time.perf_counter() - start) / len(TEXTS) / int(sys.argv[4]), out]))
    sys.exit()

library, models = sys.argv[1:]


def run(name, repack, threads, rounds=3):
    env = dict(os.environ, CRISPEMBED_ENCODER_REPACK=repack)
    path = os.path.join(models, name)
    p = subprocess.run([sys.executable, __file__, library, path, str(threads), str(rounds)],
                       env=env, capture_output=True, text=True, check=True)
    return json.loads(p.stdout.strip().split("\n")[-1])


def cosine(a, b):
    dot = sum(x * y for x, y in zip(a, b))
    return dot / (sum(x * x for x in a) * sum(y * y for y in b)) ** 0.5


reference = run("multilingual-e5-small.gguf", "0", 4, 1)[1]
for name in ("multilingual-e5-small-q8_0.gguf", "multilingual-e5-small-q4_k.gguf"):
    for threads in (1, 4):
        times, out = {"0": [], "1": []}, {}
        for _ in range(5):
            for arm in times:
                ms, out[arm] = run(name, arm, threads)
                times[arm].append(ms)
        lowest = {a: min(map(cosine, out[a], reference)) for a in out}
        print(f"{name} threads {threads}: off {statistics.median(times['0']):.1f} on {statistics.median(times['1']):.1f} ms/text"
              f" | lowest cosine to F32: off {lowest['0']:.5f} on {lowest['1']:.5f}"
              f" | on against off {min(map(cosine, out['0'], out['1'])):.6f}", flush=True)
