#!/bin/bash
# seal: the steps of wheel-builder.yml's `manylinux` job (venv, pip install,
# pip wheel, auditwheel repair, execstack check, install + OpenSSL print), run
# inside the pinned ghcr.io/pyca/cryptography-manylinux*/musllinux* image via
# `docker run -v "$PWD":/io -w /io`. GitHub now runs JS actions on Node 24,
# which needs glibc >= 2.28 (or musl >= 1.2), so actions/download-artifact and
# upload-artifact die inside the manylinux2014 (glibc 2.17) and musllinux_1_1
# (musl 1.1) images; the host does the artifact transfer and this script the
# build, with the same commands the job ran in its container.
#
# Environment: PYVER (the /opt/python/<PYVER> interpreter from the matrix),
# ABI_VERSION (cp37 for the abi3 wheels, empty for PyPy), PLAT (auditwheel
# --plat), PIP_INDEX_URL (the workflow's registry time machine).
set -ex
export RUSTUP_HOME=/root/.rustup
export PATH="/root/.cargo/bin:$PATH"
cd /io

PY="/opt/python/${PYVER}/bin/python"
if [ ! -x "$PY" ] && [ -n "${ABI_VERSION}" ]; then
    # The musllinux_1_1 image is no longer available at its 2023-10-24 build
    # (pruned from ghcr.io); the current image has no cp37 interpreter. The
    # abi3 wheel is tagged by --py-limited-api, not by the build interpreter,
    # so build it with the image's CPython 3.11 (the newest pyo3 0.18 knows).
    PY=/opt/python/cp311-cp311/bin/python
fi
"$PY" -c "import sys; print(sys.version)"

# Rust 1.73.0 was stable on the 41.0.5 release day, and the published wheels
# embed rustc 1.73.0 (cc66ad46). The 2023-10-24 images already default to it;
# the newer musllinux image does not.
rustup toolchain install 1.73.0 --profile minimal
export RUSTUP_TOOLCHAIN=1.73.0
rustc --version

# pyca/infra@ee376883 cryptography-linux/install_openssl.sh: the same
# openssl-3.1.4 sources, flags, prefix and make targets the image's
# /opt/pyca/cryptography/openssl was built with; the sources come from the
# sdist job with any seal-openssl/ backports already applied.
if command -v apk > /dev/null 2>&1; then
    apk add --no-cache perl make linux-headers
fi
curl -fsSL --retry 5 --retry-delay 5 -o /tmp/openssl-version.sh https://raw.githubusercontent.com/pyca/infra/ee376883d84680fde6ac4e34c8912be206ce59e8/cryptography-linux/openssl-version.sh
. /tmp/openssl-version.sh
rm -rf /opt/pyca/cryptography/openssl /tmp/openssl-src
mkdir -p /tmp/openssl-src
tar zxf /io/openssl-src.tar.gz -C /tmp/openssl-src
(
    cd /tmp/openssl-src
    ./config $OPENSSL_BUILD_FLAGS --prefix=/opt/pyca/cryptography/openssl --openssldir=/opt/pyca/cryptography/openssl
    make depend
    make -j4
    make install_sw install_ssldirs
)

"$PY" -m venv .venv
.venv/bin/pip install -U pip wheel cffi setuptools-rust
mkdir -p tmpwheelhouse
if [ -n "${ABI_VERSION}" ]; then
    PY_LIMITED_API="--config-settings=--build-option=--py-limited-api=${ABI_VERSION} --no-build-isolation"
fi
OPENSSL_DIR="/opt/pyca/cryptography/openssl" \
    OPENSSL_STATIC=1 \
    .venv/bin/python -m pip wheel -v $PY_LIMITED_API cryptograph*.tar.gz -w dist/ && mv dist/cryptography*.whl tmpwheelhouse
auditwheel repair --plat "${PLAT}" tmpwheelhouse/cryptograph*.whl -w wheelhouse/

# A newer auditwheel spells the compressed tag set
# manylinux2014_<arch>.manylinux_2_17_<arch>; the released wheels use the
# reverse order. Same tags, same WHEEL metadata; only the filename differs.
for whl in wheelhouse/*.whl; do
    renamed=$(echo "$whl" | sed -E 's/manylinux2014_([a-z0-9_]+)\.manylinux_2_17_([a-z0-9_]+)/manylinux_2_17_\2.manylinux2014_\1/')
    if [ "$renamed" != "$whl" ]; then mv "$whl" "$renamed"; fi
done

unzip wheelhouse/*.whl -d execstack.check
results=$(readelf -lW execstack.check/cryptography/hazmat/bindings/*.so)
count=$(echo "$results" | grep -c 'GNU_STACK.*[R ][W ]E' || true)
if [ "$count" -ne 0 ]; then
    exit 1
fi
.venv/bin/pip install cryptography --no-index -f wheelhouse/
.venv/bin/python -c "from cryptography.hazmat.backends.openssl.backend import backend;print('Loaded: ' + backend.openssl_version_text());print('Linked Against: ' + backend._ffi.string(backend._lib.OPENSSL_VERSION_TEXT).decode('ascii'))" | tee /tmp/ossl-version.txt
grep -q '^Linked Against: OpenSSL 3\.1\.4 ' /tmp/ossl-version.txt
mkdir -p cryptography-wheelhouse
mv wheelhouse/cryptography*.whl cryptography-wheelhouse/
# Let the (non-root) host upload the wheel.
chmod -R a+rwX /io/cryptography-wheelhouse
