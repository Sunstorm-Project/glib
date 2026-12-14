#!/usr/xpg4/bin/sh
# Run against the isolated installation in the Solaris guest.
set -eu
LD_PRELOAD=; export LD_PRELOAD
prefix=${1:?supply staged prefix}
LD_LIBRARY_PATH="$prefix/lib:/opt/sst/lib"
export LD_LIBRARY_PATH
test "$("$prefix/bin/gio" version)" = 2.90.2
# A version check alone passes when pthread_create resolves to a libc stub.
"$prefix/bin/gio" info /etc/hosts >/dev/null
