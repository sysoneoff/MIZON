#!/usr/bin/env bash
set -euo pipefail
mkdir -p .ci
curl --fail --location --retry 3 --output .ci/sqlcipher.c https://fsn1.your-objectstorage.com/simon-public/assets/sqlcipher/v4_10_0.c
python3 - <<'PY'
from pathlib import Path
import hashlib
expected='ea4ad61eb636a3b6b0a4d8a1b57b51af187ac8724fe853bd9ce58c7ee4054bd62c4e6d7d11788c8af9ff8e95c6a52eb36a41062172022bc1cbc0567de0aec8c1'
assert hashlib.sha512(Path('.ci/sqlcipher.c').read_bytes()).hexdigest()==expected, 'SQLCipher source checksum mismatch'
PY
gcc -O2 -fPIC -shared .ci/sqlcipher.c -o .ci/libmizon-sqlcipher.so \
  -DHAVE_STDINT_H -DSQLITE_HAS_CODEC -DSQLITE_EXTRA_INIT=sqlcipher_extra_init \
  -DSQLITE_EXTRA_SHUTDOWN=sqlcipher_extra_shutdown -DSQLITE_TEMP_STORE=2 \
  -DSQLITE_THREADSAFE=1 -DSQLITE_ENABLE_FTS5 -DSQLITE_ENABLE_JSON1 \
  -lcrypto -lpthread -ldl -lm
