#!/usr/bin/env python
import re
import json
import urllib.request
from pathlib import PurePosixPath
from urllib.parse import urlparse, unquote, quote_plus
# https://packaging.pypa.io/en/stable/version.html
from packaging.version import Version

# https://github.com/python/pythondotorg/blob/37af3d4a/apps/downloads/api.py
with urllib.request.urlopen('https://www.python.org/api/v2/downloads/release/') as resp:
    releases = json.loads(resp.read())  # array of objects describing releases

name_re = re.compile(r'^Python (?:install manager \d+\.\d+(?: beta \d+)?|([23]\.\d+\.\d+(?:(?:a|b|rc)\d+)?))$')
versions :dict[Version, str] = {}
for rel in releases:
    m = name_re.fullmatch(rel['name'])
    if not m:
        raise ValueError(f"Couldn't parse {rel['name']!r}")
    if m[1] is None:  # "install manager X.Y"
        continue
    ver = Version(m[1])
    if ver.major == 2:
        continue
    assert ver.major == 3, rel['name']
    # special case: looks like this entry is wrong
    if rel['slug'] == 'python-335-rc1':
        continue
    # parse the release id out of the resource_uri
    ru = PurePosixPath(unquote(urlparse(rel['resource_uri']).path)).parts
    if len(ru) != 6 or ru[:5] != ('/', 'api', 'v2', 'downloads', 'release'):
        raise ValueError(f"Couldn't parse {rel['resource_uri']!r}")
    rid = ru[5]
    if ver in versions:
        raise ValueError(f"Version {ver} seen twice?")
    versions[ver] = rid
if len(set(versions.values())) != len(versions):
    raise ValueError('Non unique release ID')

# https://peps.python.org/api/
with urllib.request.urlopen('https://peps.python.org/api/release-cycle.json') as resp:
    cycle = json.loads(resp.read())  # dict where key is release, e.g. "3.11", "3.12", ...
for ver, rel in cycle.items():
    if rel['status'] == 'end-of-life':
        continue
    tv = Version(ver)  # target version
    assert len(tv.release) == 2, ver
    # find the newest release for the target version
    rid = versions[max( v for v in versions if (v.major, v.minor) == tv.release )]
    with urllib.request.urlopen('https://www.python.org/api/v2/downloads/release_file/?release='+quote_plus(rid)) as resp:
        files = json.loads(resp.read())  # array of objects describing files
    found = None
    for f in files:
        if f['name'] == 'XZ compressed source tarball':
            if found:
                raise ValueError(f"Found two downloads in {files=}")
            found = f
    if not found:
        raise ValueError(f"No download found in {files=}")
    print(f"{tv}: {found['url']}")
