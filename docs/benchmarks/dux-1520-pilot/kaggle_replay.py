"""Run the frozen Dux panel on an offline Kaggle CPU worker."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

root = Path(tempfile.mkdtemp(prefix="dux-salamanca-"))
results = Path("/kaggle/working")
mounted = Path("/kaggle/input")
byt5 = next(mounted.rglob("byt5.gguf"))
canine = next(mounted.rglob("canine.gguf"))
guide = byt5.parent
revision = "1954f130d2ba20a40cd026b321edb61603b67906"
os.chdir(root)
os.environ.update(
    OMP_NUM_THREADS="2",
    OPENBLAS_NUM_THREADS="2",
    MKL_NUM_THREADS="2",
    CRISPEMBED_ENCODER_REPACK="1",
)
shutil.copytree(guide / "crispembed-source", "repo")
shutil.copytree(canine.parent / "ggml" / f"ggml-{revision}", "ggml")
for file in (
    "salamanca_infer.py",
    "salamanca_native.py",
    "byt5-stream.cpp",
    "crispembed-byt5-jsonl-smoke.py",
):
    shutil.copy(guide / file, root)


def run(command):
    print("$", " ".join(str(arg) for arg in command), flush=True)
    subprocess.run(command, check=True)


run(
    [
        "cmake",
        "-S",
        "ggml",
        "-B",
        "ggml-build",
        "-DGGML_BUILD_TESTS=OFF",
        "-DGGML_BUILD_EXAMPLES=OFF",
        "-DGGML_NATIVE=OFF",
        "-DGGML_BLAS=OFF",
        "-DGGML_OPENMP=OFF",
        "-DGGML_LLAMAFILE=ON",
        "-DCMAKE_BUILD_TYPE=Release",
    ]
)
run(["cmake", "--build", "ggml-build", "--target", "ggml", "ggml-cpu", "-j2"])
flags = [
    "g++",
    "-std=c++17",
    "-O3",
    "-Wno-unused-result",
    "-pthread",
    "-Irepo/src",
    "-Iggml/include",
]
lib = root / "ggml-build/src"
libraries = [f"-L{lib}", f"-Wl,-rpath,{lib}", "-lggml", "-lggml-base", "-lggml-cpu"]
for source, target in [
    ("repo/src/core/gguf_loader.cpp", "loader.o"),
    ("repo/src/pix2struct.cpp", "pix2struct.o"),
]:
    run(flags + ["-c", source, "-o", target])
for source, target in [
    ("repo/examples/byt5/main.cpp", "crispembed-byt5"),
    ("byt5-stream.cpp", "crispembed-byt5-stream"),
]:
    run(flags + [source, "pix2struct.o", "loader.o", *libraries, "-o", target])
run(
    flags
    + [
        "repo/tools/salamanca_canine_main.cpp",
        "repo/src/salamanca_canine.cpp",
        "loader.o",
        *libraries,
        "-o",
        "crispembed-salamanca-canine",
    ]
)
run(
    [
        sys.executable,
        "crispembed-byt5-jsonl-smoke.py",
        "./crispembed-byt5-stream",
        "./crispembed-byt5",
        byt5,
        "repo/docs/validation/byt5-salamanca/graph-development-inputs.json",
        "--rounds",
        "3",
    ]
)
metadata = {
    "source": "c964e7c48182ed505789d9674aec48d21348a049",
    "ggml": revision,
    "byt5_stream": "3b6df2b82",
    "canine_repack": True,
    "threads": 2,
    "smoke_exact_windows": 12,
}
(results / "worker.json").write_text(json.dumps(metadata, indent=2) + "\n")
started = time.monotonic()
run(
    [
        sys.executable,
        "salamanca_infer.py",
        guide / "panel.json",
        results / "predictions",
        "--backend",
        "crispembed",
        "--byt5-binary",
        root / "crispembed-byt5-stream",
        "--byt5-model",
        byt5,
        "--byt5-jsonl",
        "--canine-binary",
        root / "crispembed-salamanca-canine",
        "--canine-model",
        canine,
    ]
)
metadata["wall_seconds"] = time.monotonic() - started
(results / "worker.json").write_text(json.dumps(metadata, indent=2) + "\n")
