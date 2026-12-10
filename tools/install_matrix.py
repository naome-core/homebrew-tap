"""Plan native install tests for the changed tap packages."""
import base64
import json
import os
from pathlib import Path
import subprocess


def matrix(paths):
    cask = protocol = False
    for path in paths:
        if path.endswith(".md"):
            continue
        if path in {"Casks/naonet.rb", "tools/test_naonet.sh"}:
            cask = True
        elif path == "Formula/naome-protocol.rb":
            protocol = True
        else:
            cask = protocol = True
    return {"include": [
        {"runner": runner, "cask": cask, "protocol": protocol and runs_protocol}
        for runner, runs_protocol in [("macos-15", True), ("macos-15-intel", False),
                                      ("ubuntu-24.04", True), ("ubuntu-24.04-arm", False)]
        if cask or (protocol and runs_protocol)
    ]}


def git_paths(*args):
    return subprocess.check_output(["git", "diff", "--no-renames", "--name-only", "-z", *args]).decode().split("\0")[:-1]


def changed_paths():
    patch = os.environ.get("PACKAGE_PATCH")
    if patch:
        # The caller checks out the same base that the native jobs will patch.
        subprocess.run(["git", "apply", "--cached"], input=base64.b64decode(patch, validate=True), check=True)
        return git_paths("--cached")
    if os.environ["GITHUB_EVENT_NAME"] == "pull_request":
        return git_paths("HEAD^1", "HEAD")
    if os.environ["GITHUB_EVENT_NAME"] == "push":
        before = json.loads(Path(os.environ["GITHUB_EVENT_PATH"]).read_text())["before"]
        if before == "0" * 40:
            return ["*"]
        if subprocess.run(["git", "cat-file", "-e", before + "^{commit}"], capture_output=True).returncode:
            subprocess.run(["git", "fetch", "--no-tags", "--depth=1", "origin", before], check=True)
        return git_paths(before, "HEAD")
    raise ValueError("A release sync requires a candidate patch")


if __name__ == "__main__":
    result = matrix(changed_paths())
    if not result["include"] and os.environ.get("PACKAGE_PATCH"):
        raise ValueError("A sync candidate must exercise at least one package")
    print("matrix=" + json.dumps(result))
    print("needed=" + str(bool(result["include"])).lower())
