#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/mitmproxy/mitmproxy
        git -C mitmproxy checkout -q 9f8b2e2a6654d6b64f6a78d1d6a9a0eb3c5b556e  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd mitmproxy
        git rev-parse HEAD
        pip install -e ".[dev]"
        ;;
    run)
        cd mitmproxy
        pytest test
        ;;
    *)
        exit 1
        ;;
esac
