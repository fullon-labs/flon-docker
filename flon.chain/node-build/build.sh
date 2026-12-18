#!/bin/bash
set -e

# === 加载环境变量 ===
# CI must supply its inputs explicitly so a user's home directory cannot
# silently change the branch or image version being built.
FLON_LOAD_USER_ENV=${FLON_LOAD_USER_ENV:-"true"}
if [ "${FLON_LOAD_USER_ENV}" = "true" ] && [ -f ~/.flon.env ]; then
  source ~/.flon.env
fi

# === 默认变量 ===
DOCKER_IMG=${DOCKER_IMG:-"floncore/funod"}
FULLON_VERSION=${FULLON_VERSION:-"0.6.5"}
BRANCH=${FULLON_BRANCH:-"main"}
REPO=${REPO:-"https://github.com/fullon-labs/flon-core.git"}
MODE=${MODE:-"git"}
LOCAL_PATH=${LOCAL_PATH:-"../../"}
NODE_IMG_HEADER=${NODE_IMG_HEADER:-""}
EXPORT_DEB=${EXPORT_DEB:-"false"}
FLON_NODE_VARIANT=${FLON_NODE_VARIANT:-"core"}
BUILD_JOBS=${BUILD_JOBS:-"1"}
BUILDER_BASE_IMG="fullon/base:builder"
RUNTIME_BASE_IMG="fullon/runtime-base"

case "${FLON_NODE_VARIANT}" in
  core)
    DEB_NAME="flon-node"
    ;;
  history)
    DEB_NAME="flon-node-history"
    ;;
  *)
    echo "FLON_NODE_VARIANT must be core or history, got: ${FLON_NODE_VARIANT}" >&2
    exit 1
    ;;
esac
BUILDER_IMG="fullon/builder-${FLON_NODE_VARIANT}"

SOURCE_REV="local"
if [ "${MODE}" = "git" ]; then
  SOURCE_REV=$(git ls-remote "${REPO}" "refs/tags/${BRANCH}^{}" | awk 'NR == 1 { print $1 }')
  if [ -z "${SOURCE_REV}" ]; then
    SOURCE_REV=$(git ls-remote "${REPO}" "refs/tags/${BRANCH}" "refs/heads/${BRANCH}" | awk 'NR == 1 { print $1 }')
  fi
  if [ -z "${SOURCE_REV}" ]; then
    echo "Unable to resolve ${BRANCH} in ${REPO}" >&2
    exit 1
  fi
fi

LOCAL_PATH=$(readlink -f "${LOCAL_PATH}")

echo "======================================"
echo " DOCKER_IMG       = ${DOCKER_IMG}"
echo " FULLON_VERSION   = ${FULLON_VERSION}"
echo " BRANCH           = ${BRANCH}"
echo " MODE             = ${MODE}"
echo " LOCAL_PATH       = ${LOCAL_PATH}"
echo " REPO             = ${REPO}"
echo " SOURCE_REV       = ${SOURCE_REV}"
echo " NODE_VARIANT     = ${FLON_NODE_VARIANT}"
echo " BUILD_JOBS       = ${BUILD_JOBS}"
echo "======================================"

# === Step 0-A: 构建 builder base 镜像 ===
if [[ "$(docker images -q ${BUILDER_BASE_IMG} 2> /dev/null)" == "" ]]; then
  echo "[0A] Building base builder image..."
  docker build -f Dockerfile.base -t ${BUILDER_BASE_IMG} .
else
  echo "[0A] Builder base image already exists: ${BUILDER_BASE_IMG}"
fi

# === Step 0-B: 构建 runtime base 镜像 ===
if [[ "$(docker images -q ${RUNTIME_BASE_IMG} 2> /dev/null)" == "" ]]; then
  echo "[0B] Building runtime base image..."
  docker build -f Dockerfile.runtime.base -t ${RUNTIME_BASE_IMG} .
else
  echo "[0B] Runtime base image already exists: ${RUNTIME_BASE_IMG}"
fi

# === Step 1: 编译 .deb 包 ===
echo "[1/4] Building .deb package using Dockerfile.build..."
target=builder
if [[ ${FLON_LIMIT_BUILD:-false} == true ]]; then
  target=source
  [[ $BUILD_JOBS =~ ^[123]$ ]] || { echo "Expected 1–3 build jobs" >&2; exit 1; }
  awk '/^MemAvailable:/ {ok=($2 >= 12582912)} END {exit !ok}' /proc/meminfo || {
    echo "Less than 12 GiB available before compile" >&2
    exit 1
  }
fi
docker build --target "$target" -f Dockerfile.build -t "${BUILDER_IMG}" \
  --build-arg "BRANCH=${BRANCH}" \
  --build-arg "REPO=${REPO}" \
  --build-arg "MODE=${MODE}" \
  --build-arg "LOCAL_PATH=${LOCAL_PATH}" \
  --build-arg "FULLON_VERSION=${FULLON_VERSION}" \
  --build-arg "SOURCE_REV=${SOURCE_REV}" \
  --build-arg "NPROC=${BUILD_JOBS}" \
  --build-arg "FLON_NODE_VARIANT=${FLON_NODE_VARIANT}" .

# === Step 2: 提取 .deb 包 ===
echo "[2/4] Exporting .deb from builder..."
if [[ $target == source ]]; then
  CONTAINER_ID=$(docker create --memory=8g --memory-swap=8g --cpus=3 \
    -e FLON_LIMIT_BUILD=true -e "NPROC=$BUILD_JOBS" -e "FLON_NODE_VARIANT=$FLON_NODE_VARIANT" \
    "$BUILDER_IMG" bash /usr/local/bin/compile-package)
  trap 'docker rm -f "$CONTAINER_ID" >/dev/null 2>&1 || true' EXIT
  limits=$(docker inspect -f '{{.HostConfig.Memory}} {{.HostConfig.MemorySwap}} {{.HostConfig.NanoCpus}}' "$CONTAINER_ID")
  echo "Builder memory, memory+swap, NanoCPUs: $limits"
  [[ $limits == "8589934592 8589934592 3000000000" ]] || exit 1
  docker start -a "$CONTAINER_ID"
  [[ $(docker inspect -f '{{.State.ExitCode}} {{.State.OOMKilled}}' "$CONTAINER_ID") == '0 false' ]] || exit 1
else
  CONTAINER_ID=$(docker create "${BUILDER_IMG}")
fi
docker cp "${CONTAINER_ID}:/fullon.install.deb" ./fullon.install.deb
docker rm "${CONTAINER_ID}"
trap - EXIT

if [ "${EXPORT_DEB}" = "true" ]; then
  EXPORTED_DEB="${DEB_NAME}_${FULLON_VERSION}_amd64.deb"
  cp ./fullon.install.deb "./${EXPORTED_DEB}"
  echo "Exported package: ${EXPORTED_DEB}"
fi

# === Step 3: 构建最终运行镜像 ===
echo "[3/4] Building final runtime image..."
docker build -f Dockerfile.runtime -t "${NODE_IMG_HEADER}${DOCKER_IMG}:${FULLON_VERSION}" .

# 清理临时 .deb 文件
rm -f ./fullon.install.deb

echo "✅ Done. Final image: ${NODE_IMG_HEADER}${DOCKER_IMG}:${FULLON_VERSION}"
