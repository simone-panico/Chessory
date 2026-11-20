#!/bin/sh
set -e
cd "$CI_PRIMARY_REPOSITORY_PATH"
git submodule update --init --recursive
Packages/StockfishEngine/download-net.sh
