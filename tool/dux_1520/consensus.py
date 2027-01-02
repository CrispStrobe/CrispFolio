"""Propose same-print OCR changes from already matched lines."""

from collections import defaultdict
from difflib import SequenceMatcher
import unicodedata


def glyphs(text):
    units = []
    for char in unicodedata.normalize('NFC', text):
        if units and unicodedata.category(char).startswith('M'):
            units[-1] += char
        else:
            units.append(char)
    return units


def overlaps(first, second):
    a, b = first
    c, d = second
    if a == b or c == d:
        return max(a, c) <= min(b, d)
    return max(a, c) < min(b, d)


def line_consensus(base, lines, families):
    """Keep offsets in the NFC base line's glyphs and retain all distinct readings."""
    original = glyphs(lines[base]['text'])
    edits_by_copy = {}
    loci = set()
    for copy, line in lines.items():
        target = glyphs(line['text'])
        changes = {(a, b): ''.join(target[c:d])
                   for op, a, b, c, d in SequenceMatcher(
                       None, original, target, autojunk=False).get_opcodes() if op != 'equal'}
        edits_by_copy[copy] = changes
        loci.update(changes)

    families_present = {families.get(copy, 'unclassified') for copy in lines}
    ordered = sorted(loci)
    decisions = []
    chosen_edits = []
    for locus in ordered:
        start, end = locus
        current = ''.join(original[start:end])
        readings = defaultdict(list)
        family_readings = defaultdict(set)
        uncertain = []
        for copy, changes in edits_by_copy.items():
            family = families.get(copy, 'unclassified')
            reading = changes.get(locus, current)
            if any(other != locus and overlaps(locus, other) for other in changes):
                uncertain.append(copy)
                family_readings[family].add(None)
            else:
                readings[reading].append(copy)
                family_readings[family].add(reading)
        votes = defaultdict(list)
        for family, options in family_readings.items():
            if len(options) == 1 and None not in options:
                votes[next(iter(options))].append(family)
        conflict = any(other != locus and overlaps(locus, other) for other in ordered)
        chosen = next((reading for reading, support in votes.items()
                       if len(support) >= 2 and 2 * len(support) > len(families_present)), None)
        if chosen is None or conflict:
            status = 'needs-review'
        elif chosen == current:
            status = 'base-supported'
        else:
            status = 'proposed-change'
            chosen_edits.append((start, end, chosen))
        decisions.append({
            'glyph_range': [start, end], 'base': current, 'status': status,
            'readings': [{'text': reading, 'copies': sorted(copies),
                          'recognizer_families': sorted(votes[reading])}
                         for reading, copies in sorted(readings.items())],
            'unresolved_copies': sorted(uncertain),
        })
    for start, end, replacement in reversed(chosen_edits):
        original[start:end] = [replacement]
    return {'candidate': ''.join(original), 'decisions': decisions}
