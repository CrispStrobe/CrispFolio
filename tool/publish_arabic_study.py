"""Publish the nine reviewed files with a parent lease and verify each immutable download."""
import os
from pathlib import Path

from publish_compact_lexical import REPO, sha, require_sha

EXPECTED = {
    "lexical/v2/arabic-chainbank-v1.3/forms-ATTRIBUTION.txt":
        "8b611b50e8ffffb306c75812445fcb817098277bbd184fa4b9fd65cf94cc70f8",
    "lexical/v2/arabic-chainbank-v1.3/forms-LICENSE.txt":
        "214965747a90efe3e5268d367192bb077f1101620662cba71d59d902000b2d94",
    "lexical/v2/arabic-chainbank-v1.3/forms-NOTICE.txt":
        "ce2f9c051786a37e4eb72367e6a6c9ea256b702137d4187bb0bfbda38f860efd",
    "lexical/v2/arabic-chainbank-v1.3/forms.tsv":
        "f62134833d4f7638b5e6e453c88d8f73920613fab8c09c1bb86c6e9ed8ed90bd",
    "packs/tatoeba-ar-de.folio.gz":
        "a8fac816a597e7d3d57a3f05ac816a31bb67aa780f9783e4e5f19d9f7bd173cd",
    "packs/tatoeba-ar-en.folio.gz":
        "00e4b487f4a79b628baaf02e359ddacd66b0f4cdbe8b8217ce8ab6aeda39ca19",
    "sources/tatoeba-2026-12-26/manifest.json":
        "4ed7c12fe6a8646731e6718855b0907b598832e56f7c9a8c024ae8367db22c4a",
    "sources/tatoeba-2026-12-26/tatoeba-ar-de.tsv.gz":
        "b420dc461cd55d9389d6ff37ab94608c0879672d4667ffb7343bc9211e1d2557",
    "sources/tatoeba-2026-12-26/tatoeba-ar-en.tsv.gz":
        "6c761f80ad2f588a7c45a82ada0d267d2402e67ba97a88ebba55bc3ad6da5bc3",
}


def validate(stage):
    files = {name: stage / name for name in EXPECTED}
    for name, path in files.items():
        require_sha(path, EXPECTED[name])
    return files


def publish(stage: Path) -> str:
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    files = validate(stage)
    token = os.environ.get("HF_TOKEN")
    if not token:
        raise ValueError("Missing HF_TOKEN")
    api = HfApi(token=token)
    def remote_sha(name, rev):
        return sha(Path(hf_hub_download(REPO, name, repo_type="dataset", revision=rev, token=token)))

    # Other corpus publishers share this dataset. Retry a lost parent lease
    # only after inspecting the new revision and checking every relevant path.
    for attempt in range(3):
        parent = api.repo_info(REPO, repo_type="dataset").sha
        operations = []
        for name, path in files.items():
            if api.file_exists(REPO, name, repo_type="dataset", revision=parent):
                if remote_sha(name, parent) != sha(path):
                    raise ValueError(f"Immutable asset already exists with different bytes: {name}")
            else:
                operations.append(CommitOperationAdd(path_in_repo=name, path_or_fileobj=path))
        revision = parent
        if not operations:
            break
        try:
            revision = api.create_commit(REPO, repo_type="dataset", parent_commit=parent,
                                         operations=operations, commit_message="AR-LEX-20 Arabic principal forms and credited Tatoeba pairs").oid
            break
        except HfHubHTTPError as exc:
            if attempt == 2 or exc.response is None or exc.response.status_code not in (409, 412):
                raise
            print("Dataset changed concurrently; rechecking immutable asset paths", flush=True)
    for name, path in files.items():
        if remote_sha(name, revision) != sha(path):
            raise ValueError(f"Remote verification failed: {name}")
    print(f"Verified {len(files)} files at https://huggingface.co/datasets/{REPO}/tree/{revision}")
    return revision


if __name__ == "__main__":
    publish(Path("review"))
