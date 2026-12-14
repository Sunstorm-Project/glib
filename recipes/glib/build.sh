PKG_CODE="SSTglib"
VERSION="2.90.2"
URL="https://download.gnome.org/sources/glib/2.90/glib-${VERSION}.tar.xz"
SHA256="edf473b4f5ee70a31d2410622ee605dc4a2c8c46dbc0ec53c9abbaf3960232fd"

build_glib() {
    banner "Building: glib ${VERSION}"
    local dest="${STAGING}/glib" src="${WORK}/glib-${VERSION}"
    local archive="${SOURCES}/glib-${VERSION}.tar.xz"
    local recipe="${PACKAGES_DIR}/glib"
    rm -rf "$dest" "$src" || return 1
    ensure_deps glib || return 1
    download "$URL" "$archive" || return 1
    verify_sha256 "$archive" "$SHA256" || return 1
    tar xf "$archive" -C "$WORK" || return 1
    patch -d "$src" -p1 < "$recipe/patches/solaris-monotonic-condwait.patch" || return 1
    # Solaris 7 implements X/Open 500. libc pthread stubs pass link tests
    # but cannot start GIO workers. Keep realtime and pthread explicit.
    patch -d "$src" -p1 < "$recipe/patches/solaris7.patch" || return 1
    std_meson_build glib "$src" "$dest" \
        -Dtests=false -Dintrospection=disabled -Ddocumentation=false \
        -Dman-pages=disabled -Dselinux=disabled -Dlibmount=disabled -Dnls=disabled || return 1

    local lib="$dest$PREFIX/lib" component dynamic dependency
    local readelf="$CROSS_PREFIX/bin/$TARGET-readelf"
    for component in glib gobject gio gmodule gthread; do
        test -L "$lib/lib$component-2.0.so" &&
        test -L "$lib/lib$component-2.0.so.0" &&
        test -f "$lib/pkgconfig/$component-2.0.pc" &&
        dynamic=$("$readelf" -d "$lib/lib$component-2.0.so") &&
        grep -F "(SONAME)" <<< "$dynamic" | grep -Fq "[lib$component-2.0.so.0]" || {
            log "Missing GLib development files or incompatible SONAME for $component"
            return 1
        }
    done
    dynamic=$("$readelf" -d "$lib/libglib-2.0.so") || return 1
    for dependency in libsolcompat.so.1 libpthread.so.1 librt.so.1 libintl.so.8 libiconv.so.2 libpcre2-8.so.0; do
        grep -F "(NEEDED)" <<< "$dynamic" | grep -Fq "[$dependency]" || {
            log "GLib missing required dependency $dependency"
            return 1
        }
    done
    test -f "$lib/glib-2.0/include/glibconfig.h" || return 1
    test -f "$dest$PREFIX/include/glib-2.0/glib.h" || return 1

    # Install all pkg-config variants and the architecture-specific header.
    cp -a "$lib" "$dest$PREFIX/include" "$SYSROOT$PREFIX/" || return 1
    pkg_staging "$PKG_CODE" "$VERSION" "$dest" "$recipe"
}
