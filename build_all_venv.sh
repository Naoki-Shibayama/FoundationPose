#!/usr/bin/env bash
# Build mycpp for a Python venv. BundleSDF's optional CUDA ops are built separately.
# Usage: bash build_all_venv.sh [path/to/venv]
set -euo pipefail

PROJ_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
VENV_DIR="${1:-${VIRTUAL_ENV:-${PROJ_ROOT}/../../venv-v2bttest}}"
BUILD_DIR="${PROJ_ROOT}/mycpp/build"

if (( $# > 1 )); then
  printf 'Usage: %s [path/to/venv]\n' "$0" >&2
  exit 2
fi
if [[ ! -f "${VENV_DIR}/pyvenv.cfg" || ! -x "${VENV_DIR}/bin/python" ]]; then
  printf 'Python venv not found: %s\n' "${VENV_DIR}" >&2
  exit 2
fi

VENV_DIR="$(cd -- "${VENV_DIR}" && pwd)"
PYTHON="${VENV_DIR}/bin/python"
export CMAKE_PREFIX_PATH="${VENV_DIR}${CMAKE_PREFIX_PATH:+:${CMAKE_PREFIX_PATH}}"

cmake_args=(
  -DCMAKE_BUILD_TYPE=Release
  -DPYBIND11_FINDPYTHON=ON
  "-DPython_ROOT_DIR=${VENV_DIR}"
  "-DPython_EXECUTABLE=${PYTHON}"
)
# Prefer pybind11 from the venv, otherwise let CMake find the system package.
if pybind11_dir="$("${PYTHON}" -I -m pybind11 --cmakedir 2>/dev/null)"; then
  cmake_args+=("-Dpybind11_DIR=${pybind11_dir}")
fi

# Reconfigure against the selected interpreter even if another environment built here.
cmake -E rm -f "${BUILD_DIR}/CMakeCache.txt"
cmake -S "${PROJ_ROOT}/mycpp" -B "${BUILD_DIR}" "${cmake_args[@]}"
cmake --build "${BUILD_DIR}" --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-2}"

"${PYTHON}" -I - "${BUILD_DIR}" <<'PY'
import sys
from pathlib import Path

build_dir = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(build_dir))
import mycpp

extension = Path(mycpp.__file__).resolve()
if extension.parent != build_dir:
    raise SystemExit(f"Unexpected mycpp location: {extension}")
print(f"mycpp import OK: {extension}")
PY
