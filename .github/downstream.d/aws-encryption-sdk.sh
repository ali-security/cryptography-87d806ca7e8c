#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/awslabs/aws-encryption-sdk-python
        git -C aws-encryption-sdk-python checkout -q 3ba8019681ed95c41bb9448f0c3897d1aecc7559  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd aws-encryption-sdk-python
        git rev-parse HEAD
        pip install -e .
        pip install -r test/upstream-requirements-py311.txt
        ;;
    run)
        cd aws-encryption-sdk-python
        pytest -m local test/
        ;;
    *)
        exit 1
        ;;
esac
