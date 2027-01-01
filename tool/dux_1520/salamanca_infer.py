"""Run the pinned Salamanca expansion and boundary models on a Latin review panel."""

import argparse
import gc
import hashlib
import json
from pathlib import Path
import unicodedata

import torch
import transformers
from safetensors import safe_open
from huggingface_hub import hf_hub_download
from transformers import (
    AutoTokenizer,
    CanineConfig,
    CanineModel,
    CanineTokenizer,
    T5ForConditionalGeneration,
)

PINS = {
    "expander": (
        "mpilhlt/byt5-salamanca-abbr",
        "ee7a37cfcf3f7ef06e8de23e6e6a982c26319662",
    ),
    "expander_tokenizer": (
        "google/byt5-base",
        "92d8c008d55cf7c254915bac165171dfe6c20c44",
    ),
    "boundary": (
        "mpilhlt/canine-salamanca-boundary-classifier",
        "5502953e716422f146b277b7f8967d33fef011f3",
    ),
    "boundary_tokenizer": (
        "google/canine-s",
        "75d6d0b3f4d0bffed0ca7ddd0b73949977d4ca02",
    ),
}


def model_file(key, name):
    repo, revision = PINS[key]
    return hf_hub_download(repo, name, revision=revision, token=False)


class Boundary(torch.nn.Module):
    def __init__(self):
        super().__init__()
        repo, revision = PINS["boundary_tokenizer"]
        self.canine = CanineModel(CanineConfig.from_pretrained(repo, revision=revision))
        self.classifier = torch.nn.Linear(self.canine.config.hidden_size, 1)

    def forward(self, input_ids, attention_mask):
        hidden = self.canine(
            input_ids=input_ids, attention_mask=attention_mask
        ).last_hidden_state
        return self.classifier(hidden[:, 0, :]).squeeze(1)


def nfc(text):
    return unicodedata.normalize("NFC", text)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("panel", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument(
        "--device", default="cuda:0" if torch.cuda.is_available() else "cpu"
    )
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    device = torch.device(args.device)
    print(device, torch.__version__, flush=True)
    torch.set_num_threads(2)
    panel_bytes = args.panel.read_bytes()
    panel = json.loads(panel_bytes)
    repo, rev = PINS["expander_tokenizer"]
    tokenizer = AutoTokenizer.from_pretrained(repo, revision=rev, use_fast=False)
    repo, rev = PINS["expander"]
    model = T5ForConditionalGeneration.from_pretrained(
        repo, revision=rev, tie_word_embeddings=False, use_safetensors=True
    ).eval()
    with safe_open(
        model_file("expander", "model.safetensors"), framework="pt", device="cpu"
    ) as checkpoint:
        for name in (
            "encoder.embed_tokens.weight",
            "decoder.embed_tokens.weight",
            "lm_head.weight",
        ):
            if not torch.equal(
                model.get_parameter(name).detach(), checkpoint.get_tensor(name)
            ):
                raise ValueError(f"Checkpoint tensor changed while loading {name}")
    model = model.to(device)
    predictions = []
    for start in range(0, len(panel["abbreviations"]), 4):
        cases = panel["abbreviations"][start : start + 4]
        enc = tokenizer(
            [nfc(c["text"]) for c in cases],
            padding=True,
            truncation=True,
            max_length=512,
            return_tensors="pt",
        ).to(device)
        with torch.inference_mode():
            out = model.generate(**enc, max_length=384)
        predictions.extend(
            dict(id=c["id"], prediction=text)
            for c, text in zip(
                cases,
                tokenizer.batch_decode(out, skip_special_tokens=True),
                strict=True,
            )
        )
    (args.output / "expansions.json").write_text(
        json.dumps(predictions, ensure_ascii=False, indent=2)
    )
    print("expansions", len(predictions), flush=True)
    del model, tokenizer
    gc.collect()
    if device.type == "cuda":
        torch.cuda.empty_cache()
    br = Boundary()
    br.load_state_dict(
        torch.load(
            model_file("boundary", "best_model.pt"),
            map_location="cpu",
            weights_only=True,
        )
    )
    br = br.to(device).eval()
    repo, rev = PINS["boundary_tokenizer"]
    bc = CanineTokenizer.from_pretrained(repo, revision=rev)
    threshold = json.loads(Path(model_file("boundary", "threshold.json")).read_bytes())[
        "threshold"
    ]
    boundaries = []
    for start in range(0, len(panel["boundaries"]), 16):
        batch = panel["boundaries"][start : start + 16]
        inputs = [
            nfc(item["left"]).removesuffix("¬")[-40:] + "↵" + nfc(item["right"])[:40]
            for item in batch
        ]
        enc = bc(
            inputs,
            max_length=128,
            truncation=True,
            padding="max_length",
            return_tensors="pt",
        ).to(device)
        with torch.inference_mode():
            scores = torch.sigmoid(br(enc["input_ids"], enc["attention_mask"])).tolist()
        boundaries.extend(
            dict(id=r["id"], score=score, join=score >= threshold)
            for r, score in zip(batch, scores, strict=True)
        )
    (args.output / "boundaries.json").write_text(json.dumps(boundaries, indent=2))
    (args.output / "receipt.json").write_text(
        json.dumps(
            {
                "pins": PINS,
                "device": str(device),
                "torch": torch.__version__,
                "threshold": threshold,
                "transformers": transformers.__version__,
                "panel_sha256": hashlib.sha256(panel_bytes).hexdigest(),
            },
            indent=2,
        )
    )
    print("boundaries", len(boundaries), flush=True)


if __name__ == "__main__":
    main()
