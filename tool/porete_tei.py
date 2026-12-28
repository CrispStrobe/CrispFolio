#!/usr/bin/env python3
"""Compatibility wrapper: build Porete's Mirouer with the manuscript pipeline.

The general pipeline is tool/wikisource_manuscripts.py; work definitions live
in tool/wikisource_manuscripts_works.json.
"""
import sys

from wikisource_manuscripts import main

if __name__ == "__main__":
    sys.exit(main(["--work", "porete-mirouer-des-simples-ames", *sys.argv[1:]]))
