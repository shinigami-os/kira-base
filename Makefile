SYSROOT = $(CURDIR)/build/sysroot
INITRAMFS_ROOT = $(CURDIR)/build/initramfs-root
KERNEL_VERSION = $(shell [ -f ../shinigami/include/config/kernel.release ] && cat ../shinigami/include/config/kernel.release || echo "unknown")
KIRA_BASE_VERSION = 26.12-6
SOURCE_DIR = build/sources
MUSL_V = 1.2.6
BUSYBOX_V = 1.38.0
RUNIT_V = 2.3.1
EUDEV_V = 3.3.2
KMOD_V = 34.4
DHCPCD_V = 10.5.3
ZLIB_V = 1.4
LIBRESSL_V = 4.4.1
CURL_V = 8.24.0
ZSTD_V = 1.6.0
MINISIGN_V = 2.0.1
LIBSODIUM_V = 1.0.22
CA_CERTIFICATES_V = 2026-12-03
E2FSPROGS_V = 1.47.4
FLUX_V = 26.12-12
FLUX_COMMIT = 702ef913f7f24914bcfa64248523a8e9addffa07
INTEL_UCODE_V = 20261110
INTEL_UCODE_COMMIT = d71fe4e2f0f70a49ebbac7f2c7e915f181361974
AMD_UCODE_V = 20261124
AMD_UCODE_COMMIT = c46910a4cbd8332ac45205424c5383dfbcb99ac5
SHINIGAMI = $(CURDIR)/../shinigami
JOBS ?= 4
HARDEN = -fstack-protector-strong -fstack-clash-protection
OPT_CFLAGS = -O2 $(HARDEN)
HARDEN_LDFLAGS = -Wl,-z,relro,-z,now,-z,noexecstack
FETCH = curl -fL -o $@.part $(1) && echo "$$(grep ' $(notdir $@)$$' $(CURDIR)/sources.sha256 | cut -d' ' -f1)  $@.part" | sha256sum -c - && mv $@.part $@

MUSL_CC = $(SYSROOT)/usr/bin/musl-gcc

DOWNLOADS = \
	build/sources/musl-$(MUSL_V).tar.gz \
	build/sources/busybox-$(BUSYBOX_V).tar.bz2 \
	build/sources/runit-$(RUNIT_V).tar.gz

SYSROOT_BASE = proc sys dev dev/pts etc etc/runit etc/sv bin sbin usr usr/bin usr/lib usr/include lib var var/run var/log var/tmp home root tmp run run/udev lib/udev var/lib/dhcpcd usr/sbin var/empty etc/ssh etc/skel etc/flux var/lib/flux var/lib/flux/installed var/cache/flux etc/ssl/certs var/lib/polkit-1 run/dbus var/run/dbus run/user dev/shm
.PHONY: all clean build sysroot sources initramfs qemu soft-clean

all: build/initramfs.cpio.gz build/rootfs.tar.xz

clean:
	sudo rm -rf build

soft-clean:
	rm -rf build/stamps build/initramfs.cpio.gz build/initramfs-root build/rootfs.tar.xz
	sudo rm -rf $(SYSROOT)

#! Directories
build/stamps/:
	mkdir -p build/stamps

build/sources/:
	mkdir -p build/sources

build/sysroot/:
	mkdir -p $(SYSROOT)
	mkdir -p $(SYSROOT)/etc/runit
	mkdir -p $(SYSROOT)/etc/sv

#! Downloads
build/sources/musl-$(MUSL_V).tar.gz: | build/sources/
	$(call FETCH,https://musl.libc.org/releases/musl-$(MUSL_V).tar.gz)

build/sources/runit-$(RUNIT_V).tar.gz: | build/sources/
	$(call FETCH,https://smarden.org/runit/runit-$(RUNIT_V).tar.gz)

build/sources/busybox-$(BUSYBOX_V).tar.bz2: | build/sources/
	$(call FETCH,https://busybox.net/downloads/busybox-$(BUSYBOX_V).tar.bz2)

build/sources/eudev-$(EUDEV_V).tar.gz: | build/sources/
	$(call FETCH,https://github.com/eudev-project/eudev/releases/download/v$(EUDEV_V)/eudev-$(EUDEV_V).tar.gz)

build/sources/kmod-$(KMOD_V).tar.xz: | build/sources/
	$(call FETCH,https://www.kernel.org/pub/linux/utils/kernel/kmod/kmod-$(KMOD_V).tar.xz)

build/sources/dhcpcd-$(DHCPCD_V).tar.xz: | build/sources/
	$(call FETCH,https://github.com/NetworkConfiguration/dhcpcd/releases/download/v$(DHCPCD_V)/dhcpcd-$(DHCPCD_V).tar.xz)

build/sources/zlib-$(ZLIB_V).tar.gz: | build/sources/
	$(call FETCH,https://github.com/madler/zlib/releases/download/v$(ZLIB_V)/zlib-$(ZLIB_V).tar.gz)

build/sources/libressl-$(LIBRESSL_V).tar.gz: | build/sources/
	$(call FETCH,https://ftp.openbsd.org/pub/OpenBSD/LibreSSL/libressl-$(LIBRESSL_V).tar.gz)

build/sources/flux-$(FLUX_V)/: | build/sources/
	git clone --depth=1 --revision=$(FLUX_COMMIT) https://github.com/shinigami-os/flux $@

build/sources/intel-ucode-$(INTEL_UCODE_V)/: | build/sources/
	git clone --depth=1 --revision=$(INTEL_UCODE_COMMIT) https://github.com/intel/Intel-Linux-Processor-Microcode-Data-Files $@

build/sources/amd-ucode-$(AMD_UCODE_V)/: | build/sources/
	git clone --filter=blob:none --no-checkout --depth=1 --revision=$(AMD_UCODE_COMMIT) https://gitlab.com/kernel-firmware/linux-firmware.git $@
	cd $@ && git sparse-checkout init --cone && git sparse-checkout set amd-ucode && git checkout

build/sources/curl-$(CURL_V).tar.gz: | build/sources/
	$(call FETCH,https://curl.se/download/curl-$(CURL_V).tar.gz)

build/sources/zstd-$(ZSTD_V).tar.gz: | build/sources/
	$(call FETCH,https://github.com/facebook/zstd/releases/download/v$(ZSTD_V)/zstd-$(ZSTD_V).tar.gz)

build/sources/libsodium-$(LIBSODIUM_V).tar.gz: | build/sources/
	$(call FETCH,https://download.libsodium.org/libsodium/releases/libsodium-$(LIBSODIUM_V).tar.gz)

build/sources/minisign-$(MINISIGN_V).tar.gz: | build/sources/
	$(call FETCH,https://github.com/jedisct1/minisign/releases/download/$(MINISIGN_V)/minisign-$(MINISIGN_V).tar.gz)

build/sources/e2fsprogs-$(E2FSPROGS_V).tar.xz: | build/sources/
	$(call FETCH,https://www.kernel.org/pub/linux/kernel/people/tytso/e2fsprogs/v$(E2FSPROGS_V)/e2fsprogs-$(E2FSPROGS_V).tar.xz)

build/sources/ca-certificates-$(CA_CERTIFICATES_V).pem: | build/sources/
	$(call FETCH,https://curl.se/ca/cacert-$(CA_CERTIFICATES_V).pem)



#! Extracts
build/sources/musl-$(MUSL_V)/: build/sources/musl-$(MUSL_V).tar.gz
	tar xzf $< -C build/sources

build/sources/busybox-$(BUSYBOX_V)/: build/sources/busybox-$(BUSYBOX_V).tar.bz2
	tar xjf $< -C build/sources

build/sources/runit-$(RUNIT_V)/: build/sources/runit-$(RUNIT_V).tar.gz
	tar xzf $< -C build/sources
	mv build/sources/admin/runit-$(RUNIT_V) build/sources/runit-$(RUNIT_V)
	rm -rf build/sources/admin

build/sources/eudev-$(EUDEV_V)/: build/sources/eudev-$(EUDEV_V).tar.gz
	tar xzf $< -C build/sources

build/sources/kmod-$(KMOD_V)/: build/sources/kmod-$(KMOD_V).tar.xz
	tar xJf $< -C build/sources

build/sources/dhcpcd-$(DHCPCD_V)/: build/sources/dhcpcd-$(DHCPCD_V).tar.xz
	tar xJf $< -C build/sources

build/sources/zlib-$(ZLIB_V)/: build/sources/zlib-$(ZLIB_V).tar.gz
	tar xzf $< -C build/sources

build/sources/libressl-$(LIBRESSL_V)/: build/sources/libressl-$(LIBRESSL_V).tar.gz
	tar xzf $< -C build/sources

build/sources/curl-$(CURL_V)/: build/sources/curl-$(CURL_V).tar.gz
	tar xzf $< -C build/sources

build/sources/zstd-$(ZSTD_V)/: build/sources/zstd-$(ZSTD_V).tar.gz
	tar xzf $< -C build/sources

build/sources/libsodium-$(LIBSODIUM_V)/: build/sources/libsodium-$(LIBSODIUM_V).tar.gz
	tar xzf $< -C build/sources

build/sources/minisign-$(MINISIGN_V)/: build/sources/minisign-$(MINISIGN_V).tar.gz
	tar xzf $< -C build/sources

build/sources/e2fsprogs-$(E2FSPROGS_V)/: build/sources/e2fsprogs-$(E2FSPROGS_V).tar.xz
	tar xJf $< -C build/sources


#! Compile
build/stamps/musl.stamp: build/sources/musl-$(MUSL_V)/ | build/stamps/
	cd $(<D) && \
	./configure --prefix=$(SYSROOT)/usr --syslibdir=$(SYSROOT)/lib --enable-wrapper=gcc && \
	make -j$(JOBS) && \
	make install
	sed -i 's|-dynamic-linker $(SYSROOT)/lib/ld-musl-x86_64.so.1|-dynamic-linker /lib/ld-musl-x86_64.so.1|' $(SYSROOT)/usr/lib/musl-gcc.specs
	mv $(SYSROOT)/usr/lib/libc.so $(SYSROOT)/lib/ld-musl-x86_64.so.1
	ln -sf ../../lib/ld-musl-x86_64.so.1 $(SYSROOT)/usr/lib/libc.so

	touch $@

build/stamps/wrapper.stamp: build/stamps/musl.stamp | build/stamps/
	mkdir -p build/ssp
	rm -f build/ssp/libssp_nonshared.a
	ar rc build/ssp/libssp_nonshared.a
	sed -i 's|^-L$(SYSROOT)/usr/lib -L .%s$$|-L$(SYSROOT)/usr/lib -L$(CURDIR)/build/ssp -L .%s|' $(SYSROOT)/usr/lib/musl-gcc.specs
	sed -i 's|%{!shared: $(SYSROOT)/usr/lib/Scrt1.o}|%{!shared: %{static-pie:$(SYSROOT)/usr/lib/rcrt1.o;:$(SYSROOT)/usr/lib/Scrt1.o}}|' $(SYSROOT)/usr/lib/musl-gcc.specs
	sed -i 's|^-dynamic-linker /lib/ld-musl-x86_64.so.1 -nostdlib|%{!static:%{!static-pie:-dynamic-linker /lib/ld-musl-x86_64.so.1}} -nostdlib|; s|%{static:-static}|%{static:-static} %{static-pie:-static -pie --no-dynamic-linker -z text}|' $(SYSROOT)/usr/lib/musl-gcc.specs
	grep -q 'static-pie:$(SYSROOT)/usr/lib/rcrt1.o' $(SYSROOT)/usr/lib/musl-gcc.specs
	grep -q 'static-pie:-static -pie --no-dynamic-linker' $(SYSROOT)/usr/lib/musl-gcc.specs
	sed 's|@SYSROOT@|$(SYSROOT)|g' scripts/musl-gcc > $(SYSROOT)/usr/bin/musl-gcc
	chmod 755 $(SYSROOT)/usr/bin/musl-gcc
	touch $@

build/stamps/busybox.stamp: build/sources/busybox-$(BUSYBOX_V)/ build/stamps/kernel-headers.stamp build/stamps/wrapper.stamp | build/stamps/
	cp $(CURDIR)/config/busybox.config $(<D)/.config
	cd $(<D) && \
	make -j$(JOBS) CC=$(MUSL_CC) && \
	make install CC=$(MUSL_CC) CONFIG_PREFIX=$(SYSROOT)
	for cmd in reboot poweroff halt; do \
		case $$cmd in reboot) stop=6;; *) stop=0;; esac; \
		rm -f $(SYSROOT)/sbin/$$cmd; \
		printf '#!/bin/sh\n[ "$$1" = "-f" ] && exec /bin/busybox %s -f\nexec /sbin/runit-init %s\n' "$$cmd" "$$stop" > $(SYSROOT)/sbin/$$cmd; \
		chmod 755 $(SYSROOT)/sbin/$$cmd; \
	done
	for cmd in sv chpst runsv runsvdir svlogd; do \
		rm -f $(SYSROOT)/bin/$$cmd $(SYSROOT)/usr/bin/$$cmd $(SYSROOT)/usr/sbin/$$cmd; \
	done

	touch $@

build/stamps/runit.stamp: build/sources/runit-$(RUNIT_V)/ build/stamps/wrapper.stamp | build/stamps/
	echo "$(MUSL_CC) $(OPT_CFLAGS)" > $(<D)/src/conf-cc
	echo "$(MUSL_CC) $(HARDEN_LDFLAGS)" > $(<D)/src/conf-ld
	cd $(<D)/src && make -j$(JOBS)
	install -m 755 \
		$(<D)/src/runit \
		$(<D)/src/runit-init \
		$(<D)/src/sv \
		$(<D)/src/chpst \
		$(<D)/src/runsv \
		$(<D)/src/runsvdir \
		$(<D)/src/svlogd \
		$(SYSROOT)/sbin/
	
	touch $@

build/stamps/kmod.stamp: build/sources/kmod-$(KMOD_V)/ build/stamps/wrapper.stamp | build/stamps/
	cd $(<D) && \
	./configure \
		--host=x86_64-linux-musl \
		--prefix=/usr \
		--sysconfdir=/etc \
		--disable-tools \
		--disable-manpages \
		--without-zstd \
		--without-xz \
		--without-zlib \
		--without-openssl \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-L$(SYSROOT)/usr/lib $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)

	touch $@

build/stamps/eudev.stamp: build/sources/eudev-$(EUDEV_V)/ build/stamps/wrapper.stamp build/stamps/kmod.stamp | build/stamps/
	rm -f $(SYSROOT)/usr/lib/libkmod.la
	cd $(<D) && \
	PKG_CONFIG_PATH="$(SYSROOT)/usr/lib/pkgconfig" \
	PKG_CONFIG_LIBDIR="$(SYSROOT)/usr/lib/pkgconfig" \
	PKG_CONFIG_SYSROOT_DIR="$(SYSROOT)" \
	./configure \
		--host=x86_64-linux-musl \
		--prefix=/usr \
		--sysconfdir=/etc \
		--with-rootrundir=/run \
		--disable-manpages \
		--disable-hwdb \
		--disable-blkid \
		--disable-selinux \
		--enable-kmod \
		PKG_CONFIG=pkg-config \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-L$(SYSROOT)/lib -L$(SYSROOT)/usr/lib $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)
	find $(SYSROOT) -type l | while read link; do \
		target=$$(readlink "$$link"); \
		case "$$target" in \
			$(SYSROOT)/*) \
				newtarget=$${target#$(SYSROOT)}; \
				ln -sf "$$newtarget" "$$link"; \
				;; \
		esac; \
	done

	touch $@

build/stamps/dhcpcd.stamp: build/sources/dhcpcd-$(DHCPCD_V)/ build/stamps/eudev.stamp | build/stamps/
	cd $(<D) && \
	./configure \
		--prefix=/usr \
		--sysconfdir=/etc \
		--dbdir=/var/lib/dhcpcd \
		--libexecdir=/usr/lib/dhcpcd \
		--runstatedir=/run \
		--without-dev \
		--without-openssl \
		--host=x86_64-linux-musl \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-L$(SYSROOT)/lib -L$(SYSROOT)/usr/lib $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)

	touch $@

build/stamps/zlib.stamp: build/sources/zlib-$(ZLIB_V)/ build/stamps/wrapper.stamp | build/stamps/
	cd $(<D) && \
	CC=$(MUSL_CC) CFLAGS="$(OPT_CFLAGS)" LDFLAGS="$(HARDEN_LDFLAGS)" ./configure --prefix=/usr && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)

	touch $@

build/stamps/libressl.stamp: build/sources/libressl-$(LIBRESSL_V)/ build/stamps/wrapper.stamp | build/stamps/
	cd $(<D) && \
	./configure \
		--prefix=/usr \
		--host=x86_64-linux-musl \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-L$(SYSROOT)/lib -L$(SYSROOT)/usr/lib $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)
	rm -f $(SYSROOT)/usr/lib/libssl.la \
		$(SYSROOT)/usr/lib/libcrypto.la \
		$(SYSROOT)/usr/lib/libtls.la
	
	touch $@

build/stamps/curl.stamp: build/sources/curl-$(CURL_V)/ build/stamps/wrapper.stamp build/stamps/zlib.stamp build/stamps/libressl.stamp build/sources/ca-certificates-$(CA_CERTIFICATES_V).pem | build/stamps/
	cd $(<D) && \
	./configure \
		--prefix=/usr \
		--host=x86_64-linux-musl \
		--with-openssl=$(SYSROOT)/usr \
		--with-zlib=$(SYSROOT)/usr \
		--with-ca-bundle=/etc/ssl/certs/ca-certificates.crt \
		--without-libpsl \
		--without-brotli \
		--without-nghttp2 \
		--disable-ldap \
		--disable-shared \
		--enable-static \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-L$(SYSROOT)/usr/lib $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)

	mkdir -p $(SYSROOT)/etc/ssl/certs
	cp build/sources/ca-certificates-$(CA_CERTIFICATES_V).pem $(SYSROOT)/etc/ssl/certs/ca-certificates.crt
	
	touch $@

build/stamps/libsodium.stamp: build/sources/libsodium-$(LIBSODIUM_V)/ build/stamps/wrapper.stamp | build/stamps/
	cd $(<D) && \
	./configure \
		--prefix=/usr \
		--host=x86_64-linux-musl \
		--disable-shared \
		--enable-static \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-L$(SYSROOT)/usr/lib $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) && \
	make install DESTDIR=$(SYSROOT)
	
	touch $@

build/stamps/minisign.stamp: build/sources/minisign-$(MINISIGN_V)/ build/stamps/libsodium.stamp build/stamps/wrapper.stamp | build/stamps/
	mkdir -p $(<D)/build
	cd $(<D)/build && cmake \
		-DCMAKE_MAKE_PROGRAM=make \
		-DCMAKE_C_COMPILER=$(MUSL_CC) \
		-DCMAKE_INSTALL_PREFIX=/usr \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_C_FLAGS="$(HARDEN)" \
		-DCMAKE_EXE_LINKER_FLAGS="$(HARDEN_LDFLAGS)" \
		-DSODIUM_INCLUDE_DIR=$(SYSROOT)/usr/include \
		-DSODIUM_LIBRARY=$(SYSROOT)/usr/lib/libsodium.a \
		.. && \
	make -j$(JOBS) && make install DESTDIR=$(SYSROOT)
	
	touch $@

build/stamps/zstd.stamp: build/sources/zstd-$(ZSTD_V)/ build/stamps/wrapper.stamp | build/stamps/
	cd $(<D) && \
	LDFLAGS="$(HARDEN_LDFLAGS)" make -j$(JOBS) CC=$(MUSL_CC) PREFIX=/usr MOREFLAGS="$(HARDEN)" && \
	make install PREFIX=/usr DESTDIR=$(SYSROOT)
	
	touch $@

build/stamps/e2fsck.stamp: build/sources/e2fsprogs-$(E2FSPROGS_V)/ build/stamps/kernel-headers.stamp build/stamps/wrapper.stamp | build/stamps/
	cd $(<D) && \
	./configure \
		--host=x86_64-linux-musl \
		--disable-nls \
		--disable-uuidd \
		--disable-fuse2fs \
		--without-libarchive \
		CC=$(MUSL_CC) \
		CFLAGS="-I$(SYSROOT)/usr/include $(OPT_CFLAGS)" \
		LDFLAGS="-static $(HARDEN_LDFLAGS)" && \
	make -j$(JOBS) libs && \
	make -j$(JOBS) -C e2fsck e2fsck

	touch $@

build/stamps/flux.stamp: build/sources/flux-$(FLUX_V)/ build/stamps/wrapper.stamp | build/stamps/
	make -j$(JOBS) CC=$(MUSL_CC) EXTRA_CFLAGS="$(HARDEN)" LDFLAGS="$(HARDEN_LDFLAGS)" -C $(<D)
	install -Dm755 $(<D)/build/flux $(SYSROOT)/usr/bin/flux
	mkdir -p $(SYSROOT)/etc/flux/alpine-keys
	install -m 644 $(<D)/keys/alpine/*.rsa.pub $(SYSROOT)/etc/flux/alpine-keys/
	touch $@

build/stamps/sysroot.stamp: build/stamps/wrapper.stamp build/stamps/busybox.stamp build/stamps/runit.stamp build/stamps/eudev.stamp build/stamps/dhcpcd.stamp build/stamps/flux.stamp build/stamps/curl.stamp build/stamps/libsodium.stamp build/stamps/minisign.stamp build/stamps/zstd.stamp scripts/flux-bootstrap.sh scripts/fetch runit/1 runit/2 runit/3 $(wildcard config/etc/*) $(wildcard config/etc/**/*) $(wildcard config/lib/modules/**/*) $(wildcard services/*) $(wildcard services/**/*) | build/sysroot/
	for f in bin/busybox sbin/runit sbin/runit-init; do ! readelf -lW $(SYSROOT)/$$f | grep -q 'program interpreter' && ! readelf -dW $(SYSROOT)/$$f | grep -q NEEDED || { echo "$$f is not a static executable" >&2; exit 1; }; done
	$(SYSROOT)/bin/busybox true
	mkdir -p $(addprefix $(SYSROOT)/, $(SYSROOT_BASE))
	chmod 700 $(SYSROOT)/root
	chmod 1777 $(SYSROOT)/tmp
	chmod 1777 $(SYSROOT)/var/tmp
	chmod 755 $(SYSROOT)/run
	chmod 755 $(SYSROOT)/var/empty
	ln -sfn lib $(SYSROOT)/usr/lib64

	install -m 755 runit/1 runit/2 runit/3 $(SYSROOT)/etc/runit
	cp -a services/* $(SYSROOT)/etc/sv
	ln -sf runit-init $(SYSROOT)/sbin/init
	rm -f $(SYSROOT)/etc/sv/*/down
	cp -r config/etc/* $(SYSROOT)/etc/
	cp -r config/lib/* $(SYSROOT)/lib/
	if [ -f /opt/musl-cross/x86_64-linux-musl/lib/libgcc_s.so ]; then \
		GCCRT_LIB=/opt/musl-cross/x86_64-linux-musl/lib; \
	elif [ -f /lib/ld-musl-x86_64.so.1 ]; then \
		GCCRT_LIB=/usr/lib; \
	else \
		echo "ERROR: no musl-cross-make toolchain at /opt/musl-cross, and this" >&2; \
		echo "        isn't a musl host either (no /lib/ld-musl-x86_64.so.1)." >&2; \
		echo "        Refusing to guess a libgcc_s/libstdc++ source, since" >&2; \
		echo "        picking the glibc one by mistake silently contaminates" >&2; \
		echo "        the sysroot (breaks EGL/Mesa at runtime, see kira-base" >&2; \
		echo "        README's glibc-contamination note)." >&2; \
		exit 1; \
	fi; \
	cp -Pf $$GCCRT_LIB/libgcc_s.so* $$GCCRT_LIB/libstdc++.so* $$GCCRT_LIB/libgomp.so* $$GCCRT_LIB/libatomic.so* $(SYSROOT)/usr/lib/
	cd $(SHINIGAMI) && ./scripts/build-kira.sh -j$(JOBS)
	sudo $(MAKE) -C $(SHINIGAMI) LLVM=1 INSTALL_MOD_PATH=$(SYSROOT) modules_install
	sudo rm -f $(SYSROOT)/lib/modules/*/build
	sudo chown -R $(or $(SUDO_UID),$(shell id -u)):$(or $(SUDO_GID),$(shell id -g)) $(SHINIGAMI)
	sudo /sbin/depmod -b $(SYSROOT) $$(cat $(SHINIGAMI)/include/config/kernel.release)
	mkdir -p $(SYSROOT)/etc/ssl/certs
	mkdir -p $(SYSROOT)/run/dbus
	mkdir -p $(SYSROOT)/var/run/dbus
	sed -e 's/@MUSL_V@/$(MUSL_V)/' -e 's/@BUSYBOX_V@/$(BUSYBOX_V)/' -e 's/@RUNIT_V@/$(RUNIT_V)/' -e 's/@EUDEV_V@/$(EUDEV_V)/' -e 's/@DHCPCD_V@/$(DHCPCD_V)/' -e 's/@ZLIB_V@/$(ZLIB_V)/' -e 's/@LIBRESSL_V@/$(LIBRESSL_V)/' -e 's/@CURL_V@/$(CURL_V)/' -e 's/@ZSTD_V@/$(ZSTD_V)/' -e 's/@LIBSODIUM_V@/$(LIBSODIUM_V)/' -e 's/@MINISIGN_V@/$(MINISIGN_V)/' -e 's/@FLUX_V@/$(FLUX_V)/' scripts/flux-bootstrap.sh > $(SYSROOT)/usr/bin/flux-bootstrap.sh
	chmod 755 $(SYSROOT)/usr/bin/flux-bootstrap.sh
	install -m 755 scripts/fetch $(SYSROOT)/usr/bin/fetch
	mkdir -p $(SYSROOT)/etc/pam.d
	printf 'auth required pam_unix.so\naccount required pam_unix.so\nsession required pam_unix.so\nsession optional pam_elogind.so\n' > $(SYSROOT)/etc/pam.d/login
	sudo chmod 644 $(SYSROOT)/etc/pam.d/login
	printf 'auth include login\naccount include login\nsession include login\n' > $(SYSROOT)/etc/pam.d/polkit-1
	sudo chmod 644 $(SYSROOT)/etc/pam.d/polkit-1
	sudo chmod 640 $(SYSROOT)/etc/shadow
	chmod +x $(SYSROOT)/etc/runit/*
	chmod +x $(SYSROOT)/etc/sv/*/run
	chmod +x $(SYSROOT)/etc/sv/*/finish 2>/dev/null || true
	touch $(SYSROOT)/var/log/lastlog
	touch $(SYSROOT)/var/log/wtmp
	touch $(SYSROOT)/run/utmp
	printf '/bin/sh\n' > $(SYSROOT)/etc/shells
	mkdir -p $(SYSROOT)/run/user
	sudo chmod 1777 $(SYSROOT)/run/user
	printf 'KIRA_BASE_VERSION=%s\n' "$(KIRA_BASE_VERSION)" > $(SYSROOT)/etc/kira-release
	printf 'live /lib/ld-musl-x86_64.so.1\nlive /bin/busybox\nlive /usr/bin/curl\nlive /etc/ssl/certs/ca-certificates.crt\nlive /etc/profile\nlive /etc/zshenv\nlive /usr/sbin/dhcpcd\nlive /sbin/reboot\nlive /sbin/poweroff\nlive /sbin/halt\nrestart:eudev /usr/sbin/udevd\nboot /sbin/runit\nboot /sbin/runit-init\nboot /sbin/sv\nboot /sbin/chpst\nboot /sbin/runsv\nboot /sbin/runsvdir\nboot /sbin/svlogd\nboot /etc/runit/1\nboot /etc/runit/2\nboot /etc/runit/3\n' > $(SYSROOT)/etc/kira-update-manifest
	for svc in $(notdir $(wildcard services/*)); do \
		printf 'service /etc/sv/%s\n' "$$svc" >> $(SYSROOT)/etc/kira-update-manifest; \
	done
	for pkg in "musl $(MUSL_V)" "busybox $(BUSYBOX_V)" "xz $(BUSYBOX_V)" "tar $(BUSYBOX_V)" "runit $(RUNIT_V)" "eudev $(EUDEV_V)" "kmod-libs $(KMOD_V)" "dhcpcd $(DHCPCD_V)" "curl $(CURL_V)" "zstd $(ZSTD_V)" "minisign $(MINISIGN_V)"; do \
		set -- $$pkg; \
		printf 'register %s %s\n' "$$1" "$$2" >> $(SYSROOT)/etc/kira-update-manifest; \
		mkdir -p $(SYSROOT)/var/lib/flux/installed/$$1; \
		printf 'name = %s\nversion = %s\ninstall_date = %s\nauto_installed = 0\nsource = base\n' "$$1" "$$2" "$$(date '+%Y-%m-%d %H:%M:%S')" > $(SYSROOT)/var/lib/flux/installed/$$1/info; \
		touch $(SYSROOT)/var/lib/flux/installed/$$1/files $(SYSROOT)/var/lib/flux/installed/$$1/checksums; \
	done

	sudo chown -R root:root $(SYSROOT)
	sudo chgrp $$(awk -F: '$$1 == "shadow" { print $$3 }' $(SYSROOT)/etc/group) $(SYSROOT)/etc/shadow

	touch $@

build/stamps/kernel-headers.stamp: | build/stamps/
	make -j$(JOBS) -C $(SHINIGAMI) headers_install INSTALL_HDR_PATH=$(SYSROOT)/usr
	touch $@

build/microcode.cpio: build/sources/intel-ucode-$(INTEL_UCODE_V)/ build/sources/amd-ucode-$(AMD_UCODE_V)/ | build/
	rm -rf build/microcode-root
	mkdir -p build/microcode-root/kernel/x86/microcode
	cat build/sources/intel-ucode-$(INTEL_UCODE_V)/intel-ucode/* > build/microcode-root/kernel/x86/microcode/GenuineIntel.bin
	cat build/sources/amd-ucode-$(AMD_UCODE_V)/amd-ucode/microcode_amd*.bin > build/microcode-root/kernel/x86/microcode/AuthenticAMD.bin
	cd build/microcode-root && find . | cpio -oH newc --owner root:root > $(CURDIR)/build/microcode.cpio

build/initramfs.cpio.gz: build/stamps/sysroot.stamp build/stamps/e2fsck.stamp runit/1-initramfs build/microcode.cpio | build/
	rm -rf $(INITRAMFS_ROOT)
	mkdir -p $(INITRAMFS_ROOT)/bin \
			$(INITRAMFS_ROOT)/sbin \
	        $(INITRAMFS_ROOT)/lib \
	        $(INITRAMFS_ROOT)/proc \
	        $(INITRAMFS_ROOT)/sys \
	        $(INITRAMFS_ROOT)/dev \
	        $(INITRAMFS_ROOT)/newroot
	mkdir -p $(INITRAMFS_ROOT)/cdrom
	cp $(SYSROOT)/lib/ld-musl-x86_64.so.1 $(INITRAMFS_ROOT)/lib/
	cp $(SYSROOT)/bin/busybox $(INITRAMFS_ROOT)/bin/busybox
	install -m 755 -s build/sources/e2fsprogs-$(E2FSPROGS_V)/e2fsck/e2fsck $(INITRAMFS_ROOT)/sbin/e2fsck
	! readelf -lW $(INITRAMFS_ROOT)/sbin/e2fsck | grep -q 'program interpreter'
	for cmd in sh cat grep tr cut tail sleep mkdir basename tar ls blkid findfs cp mv rm sync; do \
		ln -sf busybox $(INITRAMFS_ROOT)/bin/$$cmd; \
	done
	ln -sf ../bin/busybox $(INITRAMFS_ROOT)/sbin/mount
	ln -sf ../bin/busybox $(INITRAMFS_ROOT)/sbin/umount
	ln -sf ../bin/busybox $(INITRAMFS_ROOT)/sbin/switch_root
	ln -sf ../bin/busybox $(INITRAMFS_ROOT)/sbin/modprobe
	mkdir -p $(INITRAMFS_ROOT)/lib/modules/$(KERNEL_VERSION)
	cp $(SYSROOT)/lib/modules/$(KERNEL_VERSION)/modules.dep $(INITRAMFS_ROOT)/lib/modules/$(KERNEL_VERSION)/
	for mod in kernel/drivers/ata/libahci.ko kernel/drivers/ata/ahci.ko \
	           kernel/drivers/cdrom/cdrom.ko kernel/drivers/scsi/sr_mod.ko \
	           kernel/drivers/virtio/virtio_pci_legacy_dev.ko kernel/drivers/virtio/virtio_pci_modern_dev.ko \
	           kernel/drivers/virtio/virtio_pci.ko kernel/drivers/block/virtio_blk.ko \
	           kernel/drivers/input/serio/i8042.ko kernel/drivers/input/serio/libps2.ko \
	           kernel/drivers/input/vivaldi-fmap.ko kernel/drivers/input/keyboard/atkbd.ko \
	           kernel/drivers/hid/hid-generic.ko; do \
		mkdir -p $(INITRAMFS_ROOT)/lib/modules/$(KERNEL_VERSION)/$$(dirname $$mod); \
		cp $(SYSROOT)/lib/modules/$(KERNEL_VERSION)/$$mod $(INITRAMFS_ROOT)/lib/modules/$(KERNEL_VERSION)/$$mod; \
	done
	cp runit/1-initramfs $(INITRAMFS_ROOT)/init
	chmod +x $(INITRAMFS_ROOT)/init
	cd $(INITRAMFS_ROOT) && find . | cpio -oH newc --owner root:root | gzip -9 > $(CURDIR)/build/initramfs-main.cpio.gz
	cat build/microcode.cpio build/initramfs-main.cpio.gz > build/initramfs.cpio.gz
	rm -f build/initramfs-main.cpio.gz

build/rootfs.tar.xz: build/stamps/sysroot.stamp | build/
	@echo "[kira-base] packaging root filesystem..."
	sudo chown root:root $(SYSROOT)
	sudo chmod 755 $(SYSROOT)
	sudo tar -cJpf $@ --numeric-owner -C $(SYSROOT) .

qemu: build/initramfs.cpio.gz
	qemu-system-x86_64 \
		-kernel $(SHINIGAMI)/arch/x86/boot/bzImage \
		-initrd build/initramfs.cpio.gz \
		-append "console=ttyS0 rdinit=/init" \
		-nographic \
		-m 512M \
		-netdev user,id=net0,hostfwd=tcp::2222-:22 \
		-device e1000,netdev=net0
