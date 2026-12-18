#!/bin/bash
set -euo pipefail
mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE="${CMAKE_BUILD_TYPE:-Release}" \
  -DCMAKE_PREFIX_PATH=/usr/lib/llvm-11 \
  -DFLON_NODE_VARIANT="${FLON_NODE_VARIANT}" ..
make -j "${NPROC}" package
cp "$(ls -t /fullon/build/flon-core-node_*-ubuntu22.04_amd64.deb | head -n 1)" /fullon.install.deb
