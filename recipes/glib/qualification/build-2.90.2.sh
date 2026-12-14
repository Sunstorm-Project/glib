# Source after common.sh with a private Solaris 7 sysroot and work directory.
# Keep the released GLib recipe in place until downstream consumers pass.
qualify_glib_2902() (
    set -eo pipefail
    local recipe="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
    local archive="$SOURCES/glib-2.90.2.tar.xz"
    download https://download.gnome.org/sources/glib/2.90/glib-2.90.2.tar.xz "$archive"
    verify_sha256 "$archive" edf473b4f5ee70a31d2410622ee605dc4a2c8c46dbc0ec53c9abbaf3960232fd
    cd "$WORK"
    mkdir glib-2.90.2
    tar xf "$archive" --strip-components=1 -C glib-2.90.2
    patch -d glib-2.90.2 -p1 < "$recipe/patches/solaris-monotonic-condwait.patch"
    patch -d glib-2.90.2 -p1 < "$recipe/qualification/solaris7-2.90.2.patch"
    std_meson_build glib "$WORK/glib-2.90.2" "$STAGING/glib" \
        -Dtests=false -Dintrospection=disabled -Ddocumentation=false \
        -Dman-pages=disabled -Dselinux=disabled -Dlibmount=disabled -Dnls=disabled
)
