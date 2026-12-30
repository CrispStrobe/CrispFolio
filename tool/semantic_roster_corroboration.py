"""Research-only addition guard over separately recomputed roster views.

This is *stability*, not independent semantic evidence. Never use a mask/slice
of scores from one roster as a substitute for recomputed competitors.
"""
from dataclasses import dataclass


@dataclass(frozen=True)
class View:
    source: tuple[str, ...]
    target: tuple[str, ...]
    baseline: frozenset[tuple[str, str]]
    proposed: frozenset[tuple[str, str]]

    def __post_init__(self):
        if (not self.source or not self.target or len(set(self.source)) != len(self.source)
                or len(set(self.target)) != len(self.target)):
            raise ValueError("Invalid candidate roster")
        if any(a not in self.source or b not in self.target
               for a, b in self.baseline | self.proposed):
            raise ValueError("Decision outside candidate roster")


def stable_additions(views, *, minimum_other=2):
    """Keep every baseline edge; add only unanimously repeated NEW edges.

    Views in a family must be the same source/target sampling profile with
    distinct rosters. Both endpoints must be present to count as an eligible
    view. Require at least two OTHER recomputations by default, rather than
    counting a one-off or treating unavailable evidence as corroboration.
    A baseline acceptance is not evidence that the new scorer independently
    proposed that edge. Ties/conflicts between new additions abstain.
    """
    if type(minimum_other) is not int or minimum_other < 1:
        raise ValueError("Require independent roster recomputations")
    rosters = [(frozenset(v.source), frozenset(v.target)) for v in views.values()]
    if len(set(rosters)) != len(rosters):
        raise ValueError("Duplicate roster cannot corroborate")
    results = {}
    for key, view in views.items():
        pending = set()
        for a,b in view.proposed - view.baseline:
            others = [v for k,v in views.items() if k != key and a in v.source and b in v.target]
            if len(others) >= minimum_other and all((a,b) in v.proposed-v.baseline for v in others):
                pending.add((a,b))
        # Do not let two different new edges corroborate one another.
        # Existing baseline edges remain intact, even if they conflict.
        results[key] = view.baseline | frozenset((a,b) for a,b in pending
            if sum(x==a or y==b for x,y in pending)==1)
    return results
