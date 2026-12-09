PKG_CODE="SSTglib"
# glib 2.58+ is meson-only; the current build.sh uses std_cross_build
# (autotools). Pinned at 2.56.4 — the last release that supports
# autotools — until the build.sh can be migrated to std_meson_build
# as part of a coordinated graphics-cluster meson migration (glib,
# pango, harfbuzz, gdk-pixbuf, cairo, pixman).
VERSION="2.56.4"
URL="https://download.gnome.org/sources/glib/2.56/glib-${VERSION}.tar.xz"
SHA256="27f703d125efb07f8a743666b580df0b4095c59fc8750e8890132c91d437504c"

build_glib() {
    banner "Building: glib ${VERSION}"
    local staging_destination="${STAGING}/glib"
    local source_directory="${WORK}/glib-${VERSION}"
    rm -rf "$staging_destination" "${source_directory}"

    ensure_deps glib

    download "${URL}" "${SOURCES}/glib-${VERSION}.tar.xz"
    verify_sha256 "${SOURCES}/glib-${VERSION}.tar.xz" "${SHA256}"
    cd "$WORK" && tar xf "${SOURCES}/glib-${VERSION}.tar.xz" || return 1
    patch -d "$source_directory" -p1 < "${PACKAGES_DIR}/glib/patches/solaris-monotonic-condwait.patch" || return 1

    # glib's cross-compile probes (glib_cv_stack_grows, glib_cv_uscore,
    # glib_cv_have_qsort_r, ac_cv_func_posix_getpwuid_r/getgrgid_r) are
    # target facts and live in cross-build-userland/sst-config.cache.
    # std_cross_build calls source_sst_cache, so they reach configure
    # via the environment — no per-package config.cache needed.
    # Solaris 7's libintl ships gettext/dgettext but not ngettext
    # (added in GNU gettext 0.10.36; Solaris libintl is older).
    # glib's configure tests for ngettext at link time and aborts
    # with "undefined reference to `ngettext'". Disable NLS so glib
    # uses its bundled fallback string passthrough rather than
    # depending on the system libintl.
    # glib 2.56.4's AM_GNU_GETTEXT runs even under --disable-nls and
    # aborts with "You must have either gettext support in your C
    # library, or use the GNU gettext library" when it can't link
    # ngettext.  The linker's `-lintl` resolves to Solaris 7's own
    # libintl.so.1 (from ${SYSROOT}/usr/lib) — which predates ngettext
    # — not our SST libintl.  Cleanest bypass: preset the cache var so
    # configure believes libc has ngettext.  With --disable-nls glib's
    # gettext wrappers are #ifdef-ed out at compile time, so the claim
    # never has to be true at link time.
    export gt_cv_func_ngettext_libc=yes
    export am_cv_func_iconv=yes
    # glib 2.56.4's --enable-compile-warnings=yes (default) injects
    # `-Werror=format-security -Werror=format=2 -Werror=pointer-arith ...`
    # via configure.ac:3518 on top of our COMMON_CFLAGS.  In the generated
    # gobject/Makefile these flags land AFTER an implicit option-parsing
    # step that drops -Wformat from the effective set, and cc1 emits
    # "-Wformat-security ignored without -Wformat" which -Werror promotes
    # to a fatal error.  Disable glib's self-added warning salvo —
    # COMMON_CFLAGS already carries matching -Wformat -Wformat-security
    # via FLAVOR_HARDENING, so coverage isn't lost.
    std_cross_build glib "${source_directory}" "$staging_destination" \
        --disable-static \
        --disable-gtk-doc \
        --disable-man \
        --disable-dtrace \
        --disable-systemtap \
        --disable-libmount \
        --disable-nls \
        --disable-compile-warnings \
        --with-pcre=internal \
        --with-libiconv=gnu \
        LIBFFI_CFLAGS="-I${SYSROOT}${PREFIX}/lib/libffi-3.4.6/include" \
        LIBFFI_LIBS="-lffi"
    unset gt_cv_func_ngettext_libc am_cv_func_iconv

    # Stage for downstream (cairo, pango, gdk-pixbuf, librsvg all need glib)
    cp -rP "${staging_destination}${PREFIX}/lib"/libglib-2.0.so* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -rP "${staging_destination}${PREFIX}/lib"/libgobject-2.0.so* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -rP "${staging_destination}${PREFIX}/lib"/libgmodule-2.0.so* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -rP "${staging_destination}${PREFIX}/lib"/libgthread-2.0.so* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -rP "${staging_destination}${PREFIX}/lib"/libgio-2.0.so* "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    cp -r  "${staging_destination}${PREFIX}/include"/* "${SYSROOT}${PREFIX}/include/" 2>/dev/null || true
    # glibconfig.h lives under lib/
    cp -r  "${staging_destination}${PREFIX}/lib/glib-2.0" "${SYSROOT}${PREFIX}/lib/" 2>/dev/null || true
    mkdir -p "${SYSROOT}${PREFIX}/lib/pkgconfig"
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/glib-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/gobject-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/gmodule-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/gthread-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/gio-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true
    cp "${staging_destination}${PREFIX}/lib/pkgconfig"/gmodule-no-export-2.0.pc \
        "${SYSROOT}${PREFIX}/lib/pkgconfig/" 2>/dev/null || true

    pkg_staging "${PKG_CODE}" "${VERSION}" "${staging_destination}" "${PACKAGES_DIR}/glib"
}
