# Bazzite with NVIDIA's open kernel modules. The tag is for people; the digest is
# what gets built. See documentation/architecture.md.
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-nvidia-open:stable@sha256:04f56e1b3dea820a3d93a9c7f592b706a4f8ad8d0a41c1fab4888ab282c15746

FROM scratch AS source
COPY system /system
COPY branding /branding

FROM ${BASE_IMAGE}

ARG LUKOS_VERSION=0.1.0-dev
ARG IMAGE_VENDOR=bigboycagan

RUN --mount=type=bind,from=source,source=/,target=/ctx \
    --mount=type=tmpfs,target=/tmp \
    LUKOS_VERSION="${LUKOS_VERSION}" IMAGE_VENDOR="${IMAGE_VENDOR}" /ctx/system/build.sh

RUN bootc container lint
