#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/pyca/pyopenssl
        git -C pyopenssl checkout -q ac15b2f96478b837a5e03a20ac59a790289c9030  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd pyopenssl
        git rev-parse HEAD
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
