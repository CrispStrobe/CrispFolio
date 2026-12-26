"""Publish the scholastic print supplement independently of the large codex jobs."""
import argparse
from pathlib import Path

from mirror_medieval_texts import process

REGISTRY = Path(__file__).with_name("medieval_scholastic.json")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    process(REGISTRY, args.output, args.publish)


if __name__ == "__main__":
    main()
