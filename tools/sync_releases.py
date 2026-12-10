"""Refresh Homebrew source pins from published NAOME release assets."""

import json
from pathlib import Path
import re
import subprocess
from urllib.request import urlopen

NETWORK_MANIFEST = "https://storage.googleapis.com/naome-network-cli-downloads/download/latest.json"
NETWORK_ASSETS = {
    "arm": "naonet-aarch64-apple-darwin.tar.gz",
    "intel": "naonet-x86_64-apple-darwin.tar.gz",
    "arm64_linux": "naonet-aarch64-unknown-linux-gnu.tar.gz",
    "x86_64_linux": "naonet-x86_64-unknown-linux-gnu.tar.gz",
}
VERSION = r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)"
SOURCE = re.compile(r'^  url "([^"]+)"\n  sha256 "([0-9a-f]{64})"$', re.MULTILINE)


def version_key(version):
    return tuple(map(int, version.split(".")))


def updated_source(name, source, release):
    """Return the revised formula or leave it pinned when no update is ready."""
    prefix = f"https://github.com/naome-core/{name}/releases/download"
    asset_name = "naome-protocol-{version}.crate".format
    pins = list(SOURCE.finditer(source))
    if len(pins) != 1:
        raise ValueError(f"{name}: expected one source URL and SHA-256 pin")

    pin = pins[0]
    pinned_url = pin[1]
    current_version = re.match(rf"{re.escape(prefix)}/v({VERSION})/", pinned_url)
    if current_version is None:
        raise ValueError(f"{name}: source URL is outside its versioned release path")
    current = current_version[1]
    if pinned_url != f"{prefix}/v{current}/{asset_name(version=current)}":
        raise ValueError(f"{name}: unexpected source asset")

    if release["draft"] or release["prerelease"]:
        return source
    tag = re.fullmatch(rf"v({VERSION})", release["tag_name"])
    if tag is None:
        print(f"::warning::{name}: latest release does not use a vX.Y.Z tag")
        return source
    version = tag[1]
    if version_key(version) <= version_key(current):
        print(f"{name}: already at {current}, latest is {version}")
        return source
    if not release.get("immutable"):
        print(f"::warning::{name}: release v{version} must be immutable")
        return source

    filename = asset_name(version=version)
    url = f"{prefix}/v{version}/{filename}"
    asset = next((item for item in release["assets"] if item["name"] == filename), None)
    if asset is None or asset["state"] != "uploaded" or asset["browser_download_url"] != url:
        print(f"::warning::{name}: release v{version} is missing the expected asset {filename}")
        return source
    digest = re.fullmatch(r"sha256:([0-9a-f]{64})", asset.get("digest") or "")
    if digest is None:
        print(f"::warning::{name}: release v{version} has no valid SHA-256 for {filename}")
        return source

    print(f"{name}: {current} -> {version}")
    replacement = f'  url "{url}"\n  sha256 "{digest[1]}"'
    return source[:pin.start()] + replacement + source[pin.end():]


def latest_protocol_release():
    body = subprocess.check_output(
        ["gh", "api", "repos/naome-core/naome-protocol/releases/latest"],
        text=True,
    )
    return json.loads(body)


def updated_network_cask(source, manifest):
    tag = re.fullmatch(rf"v({VERSION})", manifest["version"])
    if tag is None:
        raise ValueError("naonet: expected a stable vX.Y.Z release")
    version = tag[1]
    pinned = list(re.finditer(rf'^  version "({VERSION})"$', source, re.MULTILINE))
    if len(pinned) != 1:
        raise ValueError("naonet: expected one cask version pin")
    current = pinned[0][1]
    if version_key(version) < version_key(current):
        print(f"naonet: keeping {current}, manifest is older ({version})")
        return source

    updated = source[:pinned[0].start(1)] + version + source[pinned[0].end(1):]
    for key, filename in NETWORK_ASSETS.items():
        asset = manifest["assets"][filename]
        sha = asset["sha256"]
        if not re.fullmatch(r"[a-f0-9]{64}", sha) or type(asset["size"]) is not int or asset["size"] < 1:
            raise ValueError(f"naonet: invalid release manifest entry for {filename}")
        pin = rf'^([ ]+(?:sha256 )?{key}:[ ]+")[a-f0-9]{{64}}("[,]?)$'
        updated, count = re.subn(pin, rf"\g<1>{sha}\g<2>", updated, flags=re.MULTILINE)
        if count != 1:
            raise ValueError(f"naonet: expected one cask SHA-256 pin for {key}")
    if version == current and updated != source:
        raise ValueError(f"naonet: published checksums changed for v{version}")
    if updated != source:
        print(f"naonet: {current} -> {version}")
    return updated


def main():
    root = Path(__file__).resolve().parent.parent
    cask = root / "Casks" / "naonet.rb"
    formula = root / "Formula" / "naome-protocol.rb"
    cask_source = cask.read_text(encoding="utf-8")
    formula_source = formula.read_text(encoding="utf-8")
    with urlopen(NETWORK_MANIFEST, timeout=30) as response:
        manifest = json.load(response)
    cask_update = updated_network_cask(cask_source, manifest)
    formula_update = updated_source("naome-protocol", formula_source, latest_protocol_release())
    if cask_update != cask_source:
        cask.write_text(cask_update, encoding="utf-8")
    if formula_update != formula_source:
        formula.write_text(formula_update, encoding="utf-8")


if __name__ == "__main__":
    main()
