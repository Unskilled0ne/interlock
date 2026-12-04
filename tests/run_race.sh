#!/usr/bin/env bash
# Run the interlock TOCTOU-race proof in a pinned Python image. A Barrier forces
# the interleaving so the race is deterministic.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
docker run --rm -v "$PWD":/w -w /w python:3.12-slim python3 -I tests/test_interlock.py
