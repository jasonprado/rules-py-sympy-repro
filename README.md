# `aspect_rules_py` SymPy image-layer reproduction

This reproduces an `aspect_rules_py` v2 `py_image_layer` failure when an
`aspect_rules_py` binary consumes SymPy from a `rules_python` `pip.parse` hub.
It covers a gap between the existing upstream OCI tests and the existing
`rules_python` interoperability tests: neither currently builds an OCI image
from a `rules_python` pip-hub dependency.

## One-command reproduction

With Docker running:

```sh
./repro.sh
```

The script exits successfully only when it observes the specific SymPy import
failure and the malformed packaged links.

The ordinary Bazel binary works:

```sh
bazel run //:app
```

Build and run the OCI image:

```sh
bazel run //:image_load
docker run --rm rules-py-sympy-repro:latest
```

Expected: the container prints `1.12`.

Observed: Python fails while importing SymPy because files under
`sympy/external` were emitted as malformed symlinks by `py_image_layer`.

For example:

```text
sympy/external/__init__.py -> external/__init__.py
sympy/external/importtools.py -> external/importtools.py
```

## Test against an upstream checkout

The module pins `aspect_rules_py` v2.0.0-alpha.5 by default. To test a local
checkout, including current `main`:

```sh
ASPECT_RULES_PY_OVERRIDE=/path/to/rules_py ./repro.sh
```

The failure was also reproduced against upstream commit
`6c45397935c13759e95a4ede933188469e444402`.
