# Contributing to xbench

Thanks for helping. Small, plain process; no CLA and no sign-off line required. By sending a pull
request you agree your contribution is licensed under Apache-2.0, the same as the project.

## Honesty rules (they apply to code and results)

1. We publish losses as well as wins.
2. Every number must be reproducible from a committed command, pinned binaries or image digests, and
   recorded hardware.
3. No cherry-picking: every client, every trial, same host and same flag class.
4. Say what a number does not show.

A change that makes a client look better or worse for a reason other than measurement (different flags,
warm versus cold caches, skipped trials) will be declined or must be documented in the README.

## Code changes

- Python standard library only; Linux only. Keep `python -m py_compile xbench.py` and `shellcheck run.sh` clean.
- New clients: add a start template in `TEMPLATES`, a `VERSION_ARGS` entry, a pinned download with
  sha256 in `run.sh`, and a README table row. Check the flags against that client's `--help` at that version.
- Pin everything you download by sha256 or digest.
- New source files start with `SPDX-License-Identifier: Apache-2.0` and `Copyright <year> xOneSH` or your own
  copyright line.

## Submitting results

Open a GitHub issue using the "Benchmark result" template, or send the JSON file to hello@xone.sh.
Please include:

```
Command:        (exact command line, including env vars like XBENCH_DOWNLOAD_XONE=1 / SKIP=...)
xbench commit:  (git rev-parse HEAD, or tag)
Clients:        (name, version, sha256 or image digest of each binary)
Hardware:       (CPU model, cores, RAM, disk type; already inside the JSON host block)
OS / kernel:    (uname -a)
Load:           (load average before the run; the JSON records it)
Network/chain:  (dev mode, or which chain and block height for rpc/disk runs)
Raw JSON:       (attach the file, all trials)
Notes:          (anything unusual: VM, container, CPU governor, other workloads)
```

Results where xone loses are as welcome as wins; they are published with credit if you want it.

## Reporting problems

Wrong flags for a client, a pin that no longer verifies, or a number you cannot reproduce: open an issue
with the same details as above.
