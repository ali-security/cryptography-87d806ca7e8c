#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/secdev/scapy
        git -C scapy checkout -q d54a4578d7610265f4a97e0e1312d9c676f4604e  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd scapy
        git rev-parse HEAD
        pip install tox
        ;;
    run)
        cd scapy
        # this tox case uses sitepackages=true to use local cryptography
        tox -qe cryptography
        ;;
    *)
        exit 1
        ;;
esac
