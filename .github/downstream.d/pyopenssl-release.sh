#!/bin/bash -ex

case "${1}" in
    install)
        VERSION=23.2.0  # seal: latest pyOpenSSL release as of the 41.0.5 release (2023-10-24); was: $(curl https://pypi.org/pypi/pyOpenSSL/json | jq -r .info.version)
        git clone https://github.com/pyca/pyopenssl
        cd pyopenssl
        git checkout "$VERSION"
        pip install -e ".[test]"
        ;;
    run)
        cd pyopenssl
        pytest tests
        ;;
    *)
        exit 1
        ;;
esac
