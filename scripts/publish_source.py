#!/usr/bin/env python3
"""Build the SideStore source JSON.

Reads sidestore/apps.json (newest version first) and writes a finished source:
  * adds identifier + sourceURL
  * points each version at its own versioned GitHub Release asset
  * fills the real IPA size for every version that has a release
  * drops versions that have no published release
Usage: publish_source.py OUT.json [--ipa PATH --version V --build B]
"""
import argparse
import json
import os
import subprocess
import sys

REPO = "ry-pi/openalign"
SOURCE_URL = f"https://raw.githubusercontent.com/{REPO}/source/apps.json"
ASSET = "OpenAlign-unsigned.ipa"


def tag(version, build):
    return f"v{version}-{build}"


def release_size(release_tag):
    try:
        out = subprocess.run(
            ["gh", "release", "view", release_tag, "-R", REPO, "--json", "assets"],
            capture_output=True,
            text=True,
            check=True,
        ).stdout
        for asset in json.loads(out)["assets"]:
            if asset["name"] == ASSET:
                return asset["size"]
    except subprocess.CalledProcessError:
        pass
    return None


parser = argparse.ArgumentParser()
parser.add_argument("out")
parser.add_argument("--ipa")
parser.add_argument("--version")
parser.add_argument("--build")
args = parser.parse_args()

source = json.load(open("sidestore/apps.json"))
source["identifier"] = "io.github.ry-pi.openalign"
source["sourceURL"] = SOURCE_URL
for app in source["apps"]:
    kept = []
    for version in app["versions"]:
        release_tag = tag(version["version"], version["buildVersion"])
        if args.ipa and version["version"] == args.version and version["buildVersion"] == args.build:
            size = os.path.getsize(args.ipa)
        else:
            size = release_size(release_tag)
        if size is None:
            print(f"skip {release_tag}: no release", file=sys.stderr)
            continue
        version["size"] = size
        version["downloadURL"] = f"https://github.com/{REPO}/releases/download/{release_tag}/{ASSET}"
        kept.append(version)
    app["versions"] = kept
    if kept:
        app["version"] = kept[0]["version"]
        app["versionDate"] = kept[0]["date"]
        app["downloadURL"] = kept[0]["downloadURL"]
        app["size"] = kept[0]["size"]
    permissions = app.get("appPermissions")
    if not isinstance(permissions, dict) or not isinstance(permissions.get("entitlements"), list) or not isinstance(permissions.get("privacy"), dict):
        sys.exit("appPermissions must be an object with entitlements and privacy, not an array")
json.dump(source, open(args.out, "w"), indent=2)
open(args.out, "a").write("\n")
print(json.dumps(source["apps"][0]["versions"], indent=1))
