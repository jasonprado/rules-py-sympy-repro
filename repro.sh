#!/usr/bin/env bash
set -euo pipefail

bazel_args=()
if [[ -n "${ASPECT_RULES_PY_OVERRIDE:-}" ]]; then
    bazel_args+=("--override_module=aspect_rules_py=${ASPECT_RULES_PY_OVERRIDE}")
fi

echo "== The ordinary Bazel binary succeeds =="
bazel run "${bazel_args[@]}" //:app

echo "== Build and load the OCI image =="
bazel run "${bazel_args[@]}" //:image_load

echo "== The same import fails inside the image =="
set +e
container_output="$(docker run --rm rules-py-sympy-repro:latest 2>&1)"
container_status=$?
set -e
printf '%s\n' "$container_output"

if [[ $container_status -eq 0 ]]; then
    echo "FAIL: the image succeeded; the bug did not reproduce" >&2
    exit 1
fi
if [[ "$container_output" != *"cannot import name 'import_module' from 'sympy.external'"* ]]; then
    echo "FAIL: the image failed for an unexpected reason" >&2
    exit 1
fi

echo "== The packaged files are malformed symlinks =="
docker run --rm --entrypoint /bin/bash rules-py-sympy-repro:latest -lc \
    'ls -l /app.runfiles/rules_python++pip+pip_312_sympy/site-packages/sympy/external/{__init__,importtools}.py'

echo "PASS: reproduced the py_image_layer SymPy corruption"
