#!/bin/bash -ex

case "${1}" in
    install)
        git clone --filter=blob:none https://github.com/paramiko/paramiko
        git -C paramiko checkout -q 66117732de6de03914308f9a21b05b50a781d13c  # seal: pin to the last commit before the 41.0.5 release (2023-10-24); HEAD has moved on 3 years
        cd paramiko
        git rev-parse HEAD
        pip install -e .
        pip install -r dev-requirements.txt
        # seal: without a Kerberos stack every GSSAPI test skips ("No GSSAPI to test");
        # install MIT krb5 + the python bindings so they run (k5test spins up a local KDC)
        sudo apt-get update
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y libkrb5-dev krb5-user krb5-kdc krb5-admin-server
        pip install gssapi k5test pyasn1
        ;;
    run)
        cd paramiko
        # seal: these 2 GSSAPI tests fail in paramiko itself once GSSAPI is installed
        # (TypeError: GssapiWithMicAuthHandler._parse_service_request() /
        # _parse_userauth_gssapi_token() missing 1 required positional argument: 'm'),
        # unrelated to cryptography; every other GSSAPI test runs and passes
        echo "seal: DESELECTED paramiko GSSAuthTest.test_gss_auth/test_auth_trickledown: paramiko GssapiWithMicAuthHandler TypeError (missing argument 'm'), not cryptography"
        export PYTEST_ADDOPTS="${PYTEST_ADDOPTS:-} --deselect tests/test_ssh_gss.py::GSSAuthTest::test_gss_auth --deselect tests/test_ssh_gss.py::GSSAuthTest::test_auth_trickledown"
        # https://github.com/paramiko/paramiko/issues/1927
        inv test || inv test
        ;;
    *)
        exit 1
        ;;
esac
