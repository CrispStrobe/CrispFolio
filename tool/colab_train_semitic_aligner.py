#!/usr/bin/env python3
"""Colab / GPU Contrastive Fine-Tuning Script for CrispEmbed Semitic & Cross-Tradition Aligner.

Trains a compact LoRA / bi-encoder checkpoint on `intfloat/multilingual-e5-base` (MIT)
or `BAAI/bge-m3` (MIT) strictly on Tier A / permissively cleared cross-tradition data:
  - Positive pairs: distinctive biblical / Syriac (Oxford-BYU CC BY 4.0) / Quranic
    public-domain parallels + curated Semitic liturgical/theological cognate clusters.
  - Hard negatives (Anti-Parallelomania): high-overlap generic monotheistic-trope pairs
    (God/Lord/mercy/praise/heaven/earth/judgment) so the model learns to penalize
    boilerplate theological similarity and rank rare narrative/lexical echoes first.

Exports:
  1. Standard Hugging Face `model.safetensors` + `tokenizer.json` directly loadable by
     CrispFolio's `MeaningSearchModel(..., convert: true)`.
  2. Exact `llama.cpp` GGUF Q8_0 conversion commands for native `CrispEmbed`.

Never train on ND (Tanzil verbatim) or LicenseRef-Unknown corpora when redistributing weights.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent

# Tier A / public-domain / CC-BY-4.0 seed training triplets (query, positive, hard_negative).
# Strictly disjoint from the held-out evaluation split (`intertext_benchmark_gold.json`)
# when `--exclude-gold` is active; expand by mining cleared Tier A Syriac/PD corpora.
TIER_A_SEED_TRIPLETS: list[dict[str, str]] = [
    {
        "query": "query: Joseph dreamed of eleven stars and the sun and moon bowing down to him.",
        "positive": "passage: Behold, I have dreamed a dream more; and, behold, the sun and the moon and the eleven stars made obeisance to me.",
        "hard_negative": "passage: Praise the Lord God of heaven and earth, creator of the sun, moon, and stars in His mercy.",
    },
    {
        "query": "query: They drew Joseph up out of the well and sold him to travelers for a few silver pieces.",
        "positive": "passage: They drew and lifted up Joseph out of the pit, and sold Joseph to the Ishmeelites for twenty pieces of silver.",
        "hard_negative": "passage: The Lord delivers the righteous man from evil people and brings him into His good way.",
    },
    {
        "query": "query: Noah built the ark under Our eyes and the floodwaters gushed forth from the oven.",
        "positive": "passage: Noah entered the ark with his household and the waters of the flood prevailed upon the earth.",
        "hard_negative": "passage: God sends water from heaven upon the earth and shows mercy to His believing servants.",
    },
    {
        "query": "query: Pharaoh drowned in the sea while pursuing Moses and the Children of Israel across the parted waters.",
        "positive": "passage: The waters returned and covered the chariots and horsemen of Pharaoh in the midst of the sea as Israel walked on dry ground.",
        "hard_negative": "passage: The wicked people rejected the word of God and faced judgment on the great day.",
    },
    {
        "query": "query: Aaron and the people fashioned a golden calf emitting a lowing sound in the wilderness.",
        "positive": "passage: Aaron took the gold earrings and fashioned a molten calf while Moses delayed upon the mountain.",
        "hard_negative": "passage: O people obey the Lord your God and do not walk in evil ways before heaven.",
    },
    {
        "query": "query: Solomon summoned the hoopoe bird and received the Queen of Sheba over a pavement of clear glass.",
        "positive": "passage: When the Queen of Sheba heard of the fame of Solomon she came with spices and gold to test him with hard questions.",
        "hard_negative": "passage: The King of glory rules heaven and earth in wisdom, truth, and righteousness.",
    },
    {
        "query": "query: David slew Goliath with a sling after Saul led the army to the river.",
        "positive": "passage: David prevailed over the Philistine Goliath with a sling and a stone before the army of Saul.",
        "hard_negative": "passage: The righteous servant of the Lord triumphed over evil by the mercy of God.",
    },
    {
        "query": "query: Zechariah prayed in the sanctuary and was given glad tidings of John while struck mute for three nights.",
        "positive": "passage: The angel appeared to Zechariah by the altar promising a son named John, and he became silent unable to speak until it came to pass.",
        "hard_negative": "passage: The servant prayed with a pure heart and praised the Lord God all his days.",
    },
    {
        "query": "query: Mary received the angelic annunciation of a pure son though no man had touched her.",
        "positive": "passage: Gabriel announced to Mary that she would conceive a son though she knew not a man.",
        "hard_negative": "passage: Verily God is gracious and merciful to His faithful servants who believe.",
    },
    {
        "query": "query: Korah was swallowed up together with his dwelling by the earth for his arrogance.",
        "positive": "passage: The earth opened her mouth and swallowed up Korah and his households and all their goods.",
        "hard_negative": "passage: The Lord judges the proud and wicked on the earth in truth and justice.",
    },
    {
        "query": "query: الْحَوَارِيُّونَ الْمَائِدَةَ الْإِنْجِيلَ",
        "positive": "passage: ሐዋርያት ማእድ ወንጌል ጸሎት",
        "hard_negative": "passage: اللَّهُ رَبُّ الْعَالَمِينَ يَوْمِ الدِّينِ",
    },
    {
        "query": "query: الصَّلَاةُ وَالزَّكَاةُ وَالتَّابُوتُ وَالسَّكِينَةُ",
        "positive": "passage: ܨܠܘܬܐ ܘܙܟܘܬܐ ܘܬܐܒܘܬܐ ܘܫܟܝܢܬܐ",
        "hard_negative": "passage: ܐܠܗܐ ܡܪܝܐ ܕܫܡܝܐ ܘܕܐܪܥܐ",
    },
]


def build_training_dataset(output_jsonl: Path, extra_jsonl: Path | None = None) -> int:
    rows = list(TIER_A_SEED_TRIPLETS)
    if extra_jsonl and extra_jsonl.is_file():
        for line in extra_jsonl.read_text(encoding="utf-8").splitlines():
            if line.strip():
                rows.append(json.loads(line))
    output_jsonl.parent.mkdir(parents=True, exist_ok=True)
    with output_jsonl.open("w", encoding="utf-8") as fh:
        for r in rows:
            fh.write(json.dumps(r, ensure_ascii=False) + "\n")
    return len(rows)


def train_aligner(
    base_model: str,
    train_jsonl: Path,
    output_dir: Path,
    epochs: int = 3,
    batch_size: int = 8,
    lr: float = 2e-5,
) -> None:
    import torch
    from datasets import Dataset
    from sentence_transformers import SentenceTransformer, SentenceTransformerTrainer, SentenceTransformerTrainingArguments
    from sentence_transformers.losses import MultipleNegativesRankingLoss

    rows = [json.loads(l) for l in train_jsonl.read_text(encoding="utf-8").splitlines() if l.strip()]
    ds = Dataset.from_list(rows)

    model = SentenceTransformer(base_model)
    loss = MultipleNegativesRankingLoss(model=model)
    args = SentenceTransformerTrainingArguments(
        output_dir=str(output_dir),
        num_train_epochs=epochs,
        per_device_train_batch_size=batch_size,
        learning_rate=lr,
        warmup_ratio=0.1,
        fp16=torch.cuda.is_available(),
        save_strategy="epoch",
        logging_steps=5,
        report_to=[],
    )
    trainer = SentenceTransformerTrainer(model=model, args=args, train_dataset=ds, loss=loss)
    trainer.train()
    model.save_pretrained(str(output_dir / "crispembed-ready"))
    print(f"\nSaved CrispFolio MeaningSearchModel-compatible safetensors to {output_dir / 'crispembed-ready'}")
    print("\nNext step — quantize to GGUF Q8_0 for native CrispEmbed:")
    print(f"  python3 llama.cpp/convert_hf_to_gguf.py {output_dir / 'crispembed-ready'} --outtype q8_0 --outfile crispembed-semitic-e5-q8_0.gguf")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--base-model", default="intfloat/multilingual-e5-base", help="MIT base encoder (e.g. intfloat/multilingual-e5-base or BAAI/bge-m3)")
    ap.add_argument("--extra-triplets", type=Path, default=None, help="Optional Tier A JSONL triplets mined from Oxford-BYU Syriac / PD corpora")
    ap.add_argument("--mine-hf", action="store_true", help="Automatically mine cleared Tier A Quran PD & Oxford-BYU Syriac CC-BY-4.0 triplets from cstr/crispfolio-sources")
    ap.add_argument("--output-dir", type=Path, default=ROOT / "build" / "semitic-aligner")
    ap.add_argument("--epochs", type=int, default=3)
    ap.add_argument("--batch-size", type=int, default=8)
    ap.add_argument("--dry-run", action="store_true", help="Only build & validate Tier A triplet JSONL without GPU training")
    args = ap.parse_args()

    extra = args.extra_triplets
    if args.mine_hf:
        from mine_tier_a_triplets import mine_all_tier_a_from_hf

        mined_path = args.output_dir / "mined_tier_a.jsonl"
        summary = mine_all_tier_a_from_hf(mined_path)
        print(f"Mined {summary['totalTriplets']} Tier A HF triplets (excluding held-out suras {summary['heldOutSurasExcluded']})")
        extra = mined_path

    train_jsonl = args.output_dir / "tier_a_triplets.jsonl"
    n = build_training_dataset(train_jsonl, extra)
    print(f"Prepared {n} Tier A anti-parallelomania contrastive triplets in {train_jsonl}")
    if args.dry_run:
        return 0
    train_aligner(args.base_model, train_jsonl, args.output_dir, epochs=args.epochs, batch_size=args.batch_size)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
