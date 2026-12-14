#!/usr/xpg4/bin/sh
# Run after pkgadd. Ensure the loader resolves the installed closure itself.
set -eu
LD_PRELOAD= LD_LIBRARY_PATH=
unset LD_PRELOAD LD_LIBRARY_PATH
prefix=${SST_PREFIX:-/opt/sst}
gio="$prefix/bin/gio"
test "$("$gio" version)" = 2.90.2
# Version alone passes with the libc pthread stubs. File queries start workers.
"$gio" info /etc/hosts >/dev/null
umask 077
scratch=/var/tmp/glib-test.$$
mkdir "$scratch"
trap 'rm -f "$scratch/copy" "$scratch/moved"; rmdir "$scratch"' EXIT
"$gio" copy /etc/hosts "$scratch/copy"
"$gio" move "$scratch/copy" "$scratch/moved"
cmp /etc/hosts "$scratch/moved"
"$gio" remove "$scratch/moved"
test ! -f "$scratch/moved"
echo "PASS: GLib 2.90.2 GIO file operations"
