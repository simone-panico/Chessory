#!/bin/sh
set -e
cd "$(dirname "$0")"

make -C Sources/CStockfish/Stockfish/src net
mkdir -p Sources/StockfishEngine/Network
rm -f Sources/StockfishEngine/Network/*.nnue
mv Sources/CStockfish/Stockfish/src/nn-*.nnue Sources/StockfishEngine/Network/
