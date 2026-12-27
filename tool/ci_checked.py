"""Finds out whether CI has checked exactly these files before.

A pull request is checked as it would look when merged. If `main` has not moved since, the merge
gives the same files, and checking them again only holds a runner that others wait for. So a
successful run leaves an artifact named after the tree of its files and the web builds that it made,
and the daily run for `main` looks for it. Prints for the workflow:

    tests=done        if the checks need not run again
    builds=…          the web builds that are left: `both`, `store` or `none`
    tree=…            the tree of this checkout
"""

import json
import os
import subprocess
import sys
import urllib.request

# What a pull request has built (see ci_web.py), and what is left for main. `none` changed nothing
# that a build contains.
LEFT = {"both": "none", "none": "none", "standard": "store"}


def trusted(artifact, repository_id):
    """Only from this repository: a fork can upload an artifact with any name."""
    run = artifact.get("workflow_run") or {}
    return not artifact.get("expired", True) and (
        run.get("repository_id") == run.get("head_repository_id") == repository_id
    )


def left_to_do(tree, repository_id, artifacts_named):
    for built, left in LEFT.items():
        for artifact in artifacts_named(f"checked-{tree}-{built}"):
            if trusted(artifact, repository_id):
                return {"tests": "done", "builds": left}
    return {}


def _artifacts_named(name):
    request = urllib.request.Request(
        f"{os.environ['GITHUB_API_URL']}/repos/{os.environ['GITHUB_REPOSITORY']}"
        f"/actions/artifacts?per_page=100&name={name}",
        headers={
            "Authorization": f"Bearer {os.environ['GH_TOKEN']}",
            "Accept": "application/vnd.github+json",
        },
    )
    with urllib.request.urlopen(request, timeout=20) as answer:
        return json.load(answer)["artifacts"]


def main():
    tree = subprocess.check_output(["git", "rev-parse", "HEAD^{tree}"], text=True).strip()
    print(f"tree={tree}")
    if os.environ.get("GITHUB_EVENT_NAME") == "pull_request":
        return
    try:
        found = left_to_do(tree, int(os.environ["GITHUB_REPOSITORY_ID"]), _artifacts_named)
    except (OSError, ValueError, KeyError) as error:
        # Then everything is checked as before.
        print(f"::notice::No answer about earlier checks: {error}", file=sys.stderr)
        found = {}
    for key, value in found.items():
        print(f"{key}={value}")


if __name__ == "__main__":
    main()
