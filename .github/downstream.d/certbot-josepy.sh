#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/certbot/josepy
        git -C josepy checkout -q 79acf2fdd15be409652d4ae31bbd16c36c7d843a  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd josepy
        git rev-parse HEAD
        curl -sSL https://install.python-poetry.org | POETRY_VERSION=1.6.1 python3 -  # seal: installer defaults to the 2026 Poetry (no `export` built in); 1.6.1 was current at the 41.0.5 release
        "${HOME}/.local/bin/poetry" export -f constraints.txt --dev --without-hashes -o constraints.txt
        pip install -e . pytest -c constraints.txt
        ;;
    run)
        cd josepy
        pytest tests
        ;;
    *)
        exit 1
        ;;
esac
