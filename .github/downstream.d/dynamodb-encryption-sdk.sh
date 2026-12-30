#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/awslabs/aws-dynamodb-encryption-python
        git -C aws-dynamodb-encryption-python checkout -q 6e7a75ea266e65e0a18e89fe047e64ba183c0717  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd aws-dynamodb-encryption-python
        git rev-parse HEAD
        pip install -e .
        pip install -r test/upstream-requirements-py311.txt
        ;;
    run)
        cd aws-dynamodb-encryption-python
        pytest -n auto test/ -m "local and not slow and not veryslow and not nope"
        ;;
    *)
        exit 1
        ;;
esac
