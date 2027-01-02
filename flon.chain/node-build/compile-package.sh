#!/bin/bash
set -euo pipefail
mkdir -p build
cd build
cmake -DBUILD_TESTS=OFF -DCMAKE_BUILD_TYPE="${CMAKE_BUILD_TYPE:-Release}" \
  -DCMAKE_PREFIX_PATH=/usr/lib/llvm-11 \
  -DFLON_NODE_VARIANT="${FLON_NODE_VARIANT}" ..
# Build the peak-memory translation unit alone under the CI cgroup.
chain_dir=libraries/chain/CMakeFiles/flon_chain.dir
if [[ ${FLON_LIMIT_BUILD:-false} == true && -f "$chain_dir/flags.make" ]]; then
  flags=$(sed -n 's/^CXX_FLAGS = //p' "$chain_dir/flags.make")
  test -n "$flags"
  make -C libraries/chain controller.cpp.o CXX_FLAGS="$flags --param ggc-min-expand=8 --param ggc-min-heapsize=32768"
fi
make -j "${NPROC}" package
cp "$(ls -t /fullon/build/flon-core-node_*-ubuntu22.04_amd64.deb | head -n 1)" /fullon.install.deb
