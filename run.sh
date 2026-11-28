#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Copyright 2026 xOneSH
#
# xbench runner: reproduce the execution-client micro-benchmarks on your own Linux x86_64 box.
#
#   ./run.sh                                  # geth, reth, nethermind (pinned, sha256-checked)
#   XBENCH_DOWNLOAD_XONE=1 ./run.sh           # also download the pinned xone v0.2.9 release binary
#   XONE_BIN=/path/to/xone ./run.sh           # use your own xone build instead (no download)
#   ./run.sh --trials 5 --idle 60 --n 5000    # extra arguments go to xbench.py local
#
# The xone binary is NEVER downloaded unless you ask: set XBENCH_DOWNLOAD_XONE=1 or XONE_BIN.
# Pinned xone release: v0.2.9, linux-amd64, sha256 f077af9a127b21867011c06db781b342cc72dc6a37017e73be3af7a4291d5dfe
# (https://dl.xone.sh/xone/v0.2.9/xone-rs-v0.2.9-linux-amd64). To pin another build set XONE_URL and
# XONE_SHA256 together.
#
# Other clients (about 200 MB) are downloaded into a temp dir, sha256-checked, and deleted afterwards.
# Skip a client with SKIP=nethermind (comma-separated: geth,reth,nethermind).
# xbench.py is used from next to this script when present, else fetched from
# https://raw.githubusercontent.com/xOneSH/xbench/${XBENCH_REF:-main}/xbench.py
# Needs python3, curl, tar, unzip. Writes the raw JSON to $XBENCH_OUT (default ./xbench-<UTC time>.json).
set -euo pipefail

XONE_VERSION_DEFAULT="v0.2.9"
XONE_URL_DEFAULT="https://dl.xone.sh/xone/v0.2.9/xone-rs-v0.2.9-linux-amd64"
XONE_SHA256_DEFAULT="f077af9a127b21867011c06db781b342cc72dc6a37017e73be3af7a4291d5dfe"

SRC_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
WORK="$(mktemp -d -t xbench-XXXXXX)"
OUT="${XBENCH_OUT:-$PWD/xbench-$(date -u +%Y%m%dT%H%M%SZ).json}"
cleanup(){ rm -rf "$WORK"; }
trap cleanup EXIT
[ "$(uname -s)-$(uname -m)" = "Linux-x86_64" ] || { echo "xbench: Linux x86_64 only for now" >&2; exit 2; }
for t in python3 curl tar unzip; do command -v "$t" >/dev/null || { echo "xbench: needs $t" >&2; exit 2; }; done
sha(){ sha256sum "$1" | awk '{print $1}'; }
get(){ # url dest sha256
  echo "  fetching $1" >&2
  curl -fsSL --retry 3 -o "$2" "$1"
  [ "$(sha "$2")" = "$3" ] || { echo "xbench: sha256 mismatch for $1" >&2; exit 3; }
}
skip(){ case ",${SKIP:-}," in *",$1,"*) return 0;; esac; return 1; }

cd "$WORK"
if [ -n "$SRC_DIR" ] && [ -f "$SRC_DIR/xbench.py" ]; then
  cp "$SRC_DIR/xbench.py" xbench.py
else
  curl -fsSL "https://raw.githubusercontent.com/xOneSH/xbench/${XBENCH_REF:-main}/xbench.py" -o xbench.py
fi

if [ -z "${XONE_BIN:-}" ] && [ "${XBENCH_DOWNLOAD_XONE:-0}" = "1" ]; then
  if [ -n "${XONE_URL:-}" ] || [ -n "${XONE_SHA256:-}" ]; then
    if [ -z "${XONE_URL:-}" ] || [ -z "${XONE_SHA256:-}" ]; then
      echo "xbench: set XONE_URL and XONE_SHA256 together" >&2; exit 2
    fi
    get "$XONE_URL" xone "$XONE_SHA256"
  else
    echo "  xone $XONE_VERSION_DEFAULT (opt-in download)" >&2
    get "$XONE_URL_DEFAULT" xone "$XONE_SHA256_DEFAULT"
  fi
  chmod +x xone; XONE_BIN="$WORK/xone"
fi
if [ -z "${GETH_BIN:-}" ] && ! skip geth; then
  get https://gethstore.blob.core.windows.net/builds/geth-linux-amd64-1.17.10-1df30b18.tar.gz geth.tgz \
      e016aca8cc391c8d5d14dc17c9af589488d99c37ed71d892213c80757935ba64
  tar xzf geth.tgz; GETH_BIN="$WORK/geth-linux-amd64-1.17.10-1df30b18/geth"
fi
if [ -z "${RETH_BIN:-}" ] && ! skip reth; then
  get https://github.com/paradigmxyz/reth/releases/download/v2.11.0/reth-v2.11.0-x86_64-unknown-linux-gnu.tar.gz reth.tgz \
      3b4dc68d56c0690801b91f5c5aabc6014b40ac4da2ed6d8ee6209a170f6a8e11
  tar xzf reth.tgz reth; RETH_BIN="$WORK/reth"
fi
if [ -z "${NETHERMIND_BIN:-}" ] && ! skip nethermind; then
  get https://github.com/NethermindEth/nethermind/releases/download/2.2.2/nethermind-2.2.2-be201120-linux-x64.zip nm.zip \
      ab37ee6900ca86db4209e8f44409897a32587b29084c19274cc54cf8b8e23d59
  mkdir -p nm && (cd nm && unzip -q ../nm.zip) && rm -f nm.zip; NETHERMIND_BIN="$WORK/nm/nethermind"
fi

args=()
[ -z "${XONE_BIN:-}" ] || args+=(--client "xone=$XONE_BIN")
[ -z "${GETH_BIN:-}" ] || args+=(--client "geth=$GETH_BIN")
[ -z "${RETH_BIN:-}" ] || args+=(--client "reth=$RETH_BIN")
[ -z "${NETHERMIND_BIN:-}" ] || args+=(--client "nethermind=$NETHERMIND_BIN")
[ "${#args[@]}" -gt 0 ] || { echo "xbench: no clients selected" >&2; exit 2; }
[ -n "${XONE_BIN:-}" ] || echo "xbench: xone not included (set XBENCH_DOWNLOAD_XONE=1 or XONE_BIN=...)" >&2

python3 xbench.py local "${args[@]}" --out "$OUT" "$@" >/dev/null
python3 - "$OUT" <<'PY'
import json, sys
d = json.load(open(sys.argv[1])); h = d["host"]
print(f"\nxbench {h['date_utc']}  {h['cpu']}  {h['cores']} cores  {h['mem_gb']} GB  load {' '.join(h['loadavg'])}")
print(f"{'client':8} {'binary MB':>9} {'start->RPC s':>12} {'idle RSS MB':>11} {'blockNumber p50/p99 ms':>23} {'eth_call p50/p99 ms':>20}")
for r in d["results"]:
    m = r.get("median") or {}
    if r.get("error"): m = {"start_to_rpc_s": "error"}
    print(f"{r['client']:8} {r['binary_bytes']/1e6:9.1f} {m.get('start_to_rpc_s','-'):>12} {m.get('idle_rss_mb','-'):>11} "
          f"{str(m.get('blockNumber_p50_ms','-'))+' / '+str(m.get('blockNumber_p99_ms','-')):>23} "
          f"{str(m.get('call_p50_ms','-'))+' / '+str(m.get('call_p99_ms','-')):>20}   {r.get('version','')}")
print(f"\nraw JSON: {sys.argv[1]}\nSend yours (see CONTRIBUTING.md) or open an issue.")
PY
