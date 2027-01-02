"""Run published CrispEmbed Salamanca GGUFs and return review predictions."""

import hashlib
import json
import math
import os
from pathlib import Path
import subprocess
import tempfile
import unicodedata


THRESHOLD = 0.0016470615519210696
PINS = {
    "expander": {
        "repo": "cstr/byt5-salamanca-abbr-GGUF",
        "revision": "bba4a9d1986f81b1b2adc12ccd17f11bc1ac2573",
        "variants": {
            "a40d20eb3e8a26639db93031c3afcd87e5a6562b5df53bfbd2392adcaa2d4fa7": "F16",
            "70d5e82bf109de83ad60dae4547ce929fff09b054a1b42a401cc5f27ebc298d3": "Q8_0",
        },
    },
    "boundary": {
        "repo": "cstr/canine-salamanca-boundary-GGUF",
        "revision": "a621f799ee21871350a775666eac6e54e84235ae",
        "variants": {
            "c025f9c1dc91f77b0d0ac3461ced536de19495312f0447cf60e874f3e80148d1": "F16",
            "83e7031e2cc5c9cb1e605c8b1e841a0437fd0e0644bbf8729af7d1f74ac36540": "Q8_0",
        },
    },
}


def nfc(text):
    return unicodedata.normalize("NFC", text)


def boundary_lines(row):
    return nfc(row["left"]).removesuffix("¬"), nfc(row["right"])


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def engine(role, binary, weights):
    if binary is None or weights is None:
        raise ValueError(f"{role} needs its CrispEmbed executable and model file")
    pin = PINS[role]
    sha = digest(weights)
    precision = pin["variants"].get(sha)
    if precision is None:
        raise ValueError(f"{role} GGUF does not match a pinned F16 or Q8_0 release")
    return [binary.resolve(strict=True), weights.resolve(strict=True)], {
        "repo": pin["repo"],
        "revision": pin["revision"],
        "precision": precision,
        "sha256": sha,
        "executable_sha256": digest(binary),
    }


def invoke(command, role, payload=None):
    env = os.environ | {"CRISPEMBED_PIX2STRUCT_ENC_GPU": "0"}
    child = subprocess.run(
        command, input=payload, capture_output=True, check=False, env=env
    )
    if child.returncode != 0:
        details = child.stderr.decode("utf-8", errors="replace").strip()
        raise RuntimeError(
            f"{role} failed with exit status {child.returncode}\n{details}"
        )
    return child.stdout.decode("utf-8")


def expansion_payloads(rows):
    for row in rows:
        payload = nfc(row["text"]).encode("utf-8")
        if not payload or len(payload) > 511:
            raise ValueError(
                f"{row['id']} needs 1 through 511 NFC UTF-8 bytes for ByT5"
            )
        yield row["id"], payload


def stream_expansions(command, payloads):
    requests = b"".join(
        (
            json.dumps(
                {"id": label, "text": payload.decode("utf-8")}, ensure_ascii=False
            )
            + "\n"
        ).encode("utf-8")
        for label, payload in payloads
    )
    stdout = invoke(command + ["--jsonl"], "ByT5 JSONL", requests)
    if not stdout.endswith("\n"):
        raise ValueError("ByT5 JSONL returned an incomplete record")
    records = stdout.removesuffix("\n").split("\n")
    if len(records) != len(payloads):
        raise ValueError("ByT5 JSONL returned a different number of rows")
    predictions = []
    for (label, _), record in zip(payloads, records, strict=True):
        row = json.loads(record)
        if (
            not isinstance(row, dict)
            or row.get("id") != label
            or not isinstance(row.get("text"), str)
        ):
            raise ValueError(f"Unexpected ByT5 JSONL result for {label}")
        predictions.append({"id": label, "prediction": row["text"]})
    return predictions


def boundary_tsv(rows):
    for row in rows:
        parts = (row["id"], *boundary_lines(row))
        if not all(
            part.strip() and not any(c in part for c in "\t\r\n\0") for part in parts
        ):
            raise ValueError(f"{row['id']} has an empty or invalid boundary TSV field")
        yield "\t".join(parts) + "\n"


def parse_boundaries(output, rows):
    lines = (
        output.replace("\r\n", "\n").removesuffix("\n").split("\n") if output else []
    )
    if len(lines) != len(rows):
        raise ValueError("CANINE returned a different number of rows")
    results = []
    for line, row in zip(lines, rows, strict=True):
        fields = line.split("\t")
        if len(fields) != 4 or fields[0] != row["id"] or fields[3] not in ("0", "1"):
            raise ValueError(f"Unexpected CANINE result for {row['id']}")
        logit, score = map(float, fields[1:3])
        if not math.isfinite(logit) or not 0 <= score <= 1:
            raise ValueError(f"Invalid CANINE score for {row['id']}")
        results.append(
            dict(id=row["id"], logit=logit, score=score, join=fields[3] == "1")
        )
    return results


def infer_native(panel, args):
    expansions, boundaries = [], []
    receipt = {
        "backend": "crispembed",
        "device": "cpu",
        "threshold": THRESHOLD,
        "pins": {},
    }
    commands = {}
    for role, cases, binary, model in (
        ("expander", panel["abbreviations"], args.byt5_binary, args.byt5_model),
        ("boundary", panel["boundaries"], args.canine_binary, args.canine_model),
    ):
        if cases:
            commands[role], receipt["pins"][role] = engine(role, binary, model)

    payloads = list(expansion_payloads(panel["abbreviations"]))
    if panel["boundaries"]:
        padding = "fixed" if args.canine_fixed_padding else "compact"
        receipt["canine"] = {"batch_size": args.canine_batch_size, "padding": padding}
        with tempfile.TemporaryDirectory(prefix="salamanca-") as directory:
            pairs = Path(directory) / "pairs.tsv"
            with pairs.open("w", encoding="utf-8", newline="") as stream:
                stream.writelines(boundary_tsv(panel["boundaries"]))
            command = commands["boundary"] + [
                pairs,
                "--batch-size",
                str(args.canine_batch_size),
            ]
            if padding == "compact":
                command.append("--compact-padding")
            boundaries = parse_boundaries(
                invoke(command, "CANINE"), panel["boundaries"]
            )
        print("boundaries", len(boundaries), flush=True)

    if payloads:
        if args.byt5_jsonl:
            expansions = stream_expansions(commands["expander"], payloads)
            receipt["byt5"] = {"mode": "persistent-jsonl"}
        else:
            receipt["byt5"] = {"mode": "one-process-per-window"}
            for label, payload in payloads:
                prediction = invoke(commands["expander"], f"ByT5 for {label}", payload)
                expansions.append(dict(id=label, prediction=prediction))
    print("expansions", len(expansions), flush=True)
    return expansions, boundaries, receipt
