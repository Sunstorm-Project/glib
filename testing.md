# GLib 2.56.4 testing

The SVR4 package installed with pkgadd on Solaris 7 SPARC in QEMU and passed pkgchk. Created a GObject and verified a condition-variable timeout and a worker-thread wakeup.

## GLib 2.90.2 upgrade checks

Run `recipes/glib/test.sh` after installing the package on Solaris 7 SPARC.
The script unsets loader overrides and exercises GIO file operations, including
a file query that requires working pthreads. The trash portal returns
`G_IO_ERROR_NOT_SUPPORTED` when Solaris cannot enforce `O_NOFOLLOW`.

Build the consumer before upgrading, retain the executable and run it again
after the upgrade. Then rebuild it using the new headers and repeat the test.

```sh
export PATH=/opt/sst/bin:/usr/bin
export PKG_CONFIG_PATH=/opt/sst/lib/pkgconfig
gcc -o glib-consumer recipes/glib/tests/consumer.c \
    -Wl,-R,/opt/sst/lib $(pkg-config --cflags --libs gio-2.0 gmodule-2.0 gthread-2.0)
LD_PRELOAD= LD_LIBRARY_PATH=
unset LD_PRELOAD LD_LIBRARY_PATH
./glib-consumer
```

Verify that the executable reports the installed GLib runtime version.
Check the timeout and worker wakeup as well as GObject, GModule, file
operations and PCRE2 regular expressions. Run an existing graphics client
using Cairo and Pango to exercise font and text handling.

The optional development scripts `glib-mkenums`, `glib-genmarshal`,
`gdbus-codegen` and `gtester-report` require Python 3. Install SSTpy3 and
include `/opt/sst/bin` in PATH when using them.
