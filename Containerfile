# Bazzite with NVIDIA's open kernel modules. The tag is for people; the digest is
# what gets built. See documentation/architecture.md.
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-nvidia-open:stable@sha256:04f56e1b3dea820a3d93a9c7f592b706a4f8ad8d0a41c1fab4888ab282c15746

FROM scratch AS source
COPY system /system
COPY branding /branding

# Built on the same system that it will run on. Nothing else from here is kept.
FROM ${BASE_IMAGE} AS applications
RUN dnf5 --assumeyes --setopt=install_weak_deps=False install \
    cmake gcc-c++ ninja-build appstream-qt-devel flatpak-devel kf6-ki18n-devel \
    qt6-qtbase-devel qt6-qtdeclarative-devel cpio glibc-static
COPY applications /applications
RUN set -e; for name in control-center store; do \
        cmake -S "/applications/${name}" -B "/tmp/${name}" -G Ninja \
            -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr; \
        cmake --build "/tmp/${name}"; \
        ctest --test-dir "/tmp/${name}" --output-on-failure; \
        DESTDIR=/out cmake --install "/tmp/${name}" --strip; \
    done
# See applications/start-windows/start-windows.c.
RUN set -e; mkdir -p /tmp/start-windows /out/usr/lib/lukos; cd /tmp/start-windows; \
    gcc -std=gnu11 -O2 -Wall -Wextra -Werror -static -s -o init /applications/start-windows/start-windows.c; \
    touch --date=@0 init; \
    echo init | cpio --quiet --create --format=newc --owner=0:0 --reproducible \
        >/out/usr/lib/lukos/start-windows.img

FROM ${BASE_IMAGE}

ARG LUKOS_VERSION=0.1.0-dev
ARG IMAGE_VENDOR=bigboycagan

# Without these, bootc shows Bazzite's name and version.
LABEL org.opencontainers.image.title="LUK OS" \
    org.opencontainers.image.description="A Linux distribution for gaming, software development and everyday use" \
    org.opencontainers.image.version="${LUKOS_VERSION}" \
    org.opencontainers.image.source="https://github.com/${IMAGE_VENDOR}/luk-os" \
    org.opencontainers.image.url="https://github.com/${IMAGE_VENDOR}/luk-os" \
    org.opencontainers.image.documentation="https://github.com/${IMAGE_VENDOR}/luk-os" \
    org.opencontainers.image.vendor="${IMAGE_VENDOR}" \
    io.artifacthub.package.logo-url="" \
    io.artifacthub.package.readme-url="https://raw.githubusercontent.com/${IMAGE_VENDOR}/luk-os/main/README.md"

COPY --from=applications /out/usr /usr

RUN --mount=type=bind,from=source,source=/,target=/ctx \
    --mount=type=tmpfs,target=/tmp \
    LUKOS_VERSION="${LUKOS_VERSION}" IMAGE_VENDOR="${IMAGE_VENDOR}" /ctx/system/build.sh

RUN bootc container lint
