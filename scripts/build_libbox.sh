#!/usr/bin/env bash
# Builds official SagerNet/sing-box libbox.aar (pinned to v1.11.15) into
# flutter_app/android/app/libs/libbox.aar using sing-box's official build_libbox tool.
#
# Requirements:
#   - Go 1.24.x (with $GOPATH/bin on PATH)
#   - OpenJDK 17 (required by SagerNet/sing-box v1.11.15 cmd/internal/build_libbox)
#   - Android SDK ($ANDROID_HOME) + Android NDK 28.0.13004108
set -euo pipefail

SING_BOX_TAG="${SING_BOX_TAG:-v1.11.15}"
GOMOBILE_VERSION="${GOMOBILE_VERSION:-v0.1.4}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_DIR="${SCRIPT_DIR}/../android/app/libs"
WORK_DIR="${WORK_DIR:-$(mktemp -d)}"

cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

echo "Building SagerNet/sing-box ${SING_BOX_TAG} libbox.aar..."
go install -v "github.com/sagernet/gomobile/cmd/gomobile@${GOMOBILE_VERSION}"
go install -v "github.com/sagernet/gomobile/cmd/gobind@${GOMOBILE_VERSION}"
export PATH="$(go env GOPATH)/bin:$PATH"
gomobile init

git clone --depth 1 --branch "${SING_BOX_TAG}" https://github.com/SagerNet/sing-box.git "${WORK_DIR}/sing-box"
env --chdir="${WORK_DIR}/sing-box" go run ./cmd/internal/build_libbox -target android

mkdir -p "${OUT_DIR}"
cp "${WORK_DIR}/sing-box/libbox.aar" "${OUT_DIR}/libbox.aar"
ls -lh "${OUT_DIR}/libbox.aar"
