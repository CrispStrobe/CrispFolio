"""Takes the transformer out of a spaCy pipeline of the kind `_trf`, such as those of greCy.

    python -I grecy_transformer.py grc_proiel_trf-3.7.5-py3-none-any.whl FOLDER

FOLDER then holds config.json, tokenizer.json and model.safetensors, as Hugging Face
publishes models, and rest.zip with all other parts of the pipeline.
`tool/grecy_pack.dart` makes one small package of them. Needs msgpack, torch and safetensors.
"""

import io
import json
import pathlib
import sys
import zipfile

import msgpack
import torch
from safetensors.torch import load, save_file

wheel, folder = sys.argv[1], pathlib.Path(sys.argv[2])
folder.mkdir(parents=True, exist_ok=True)
# Documentation, and names of vectors that the pipeline does not have.
unused = ("README.md", "tokenizer", "vocab/key2row", "vocab/vectors", "vocab/vectors.cfg")


def unpack(data):
    return msgpack.unpackb(data, raw=False, strict_map_key=False)


with zipfile.ZipFile(wheel) as whole, zipfile.ZipFile(
    folder / "rest.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=9
) as rest:
    root = min((n for n in whole.namelist() if n.endswith("/config.cfg")), key=len)[: -len("config.cfg")]
    for name in whole.namelist():
        inside = name[len(root) :]
        if name.startswith(root) and not name.endswith("/") and inside not in unused:
            if not inside.startswith("transformer/"):
                rest.writestr("pipeline/" + inside, whole.read(name))
    shims = unpack(whole.read(root + "transformer/model"))["shims"]

[data] = [shim for shims_of_layer in shims for shim in shims_of_layer]
model = unpack(data)
(folder / "config.json").write_text(json.dumps(model["config"]))
tokenizer = model["tokenizer"]["tokenizer.json"]
(folder / "tokenizer.json").write_bytes(tokenizer if isinstance(tokenizer, bytes) else tokenizer.encode())
state = model["state"]
weights = torch.load(io.BytesIO(state), weights_only=True, map_location="cpu") if state[:2] == b"PK" else load(state)
save_file({k: v.clone().contiguous() for k, v in weights.items() if v.is_floating_point()}, folder / "model.safetensors")
