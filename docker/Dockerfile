# Headless oavp runtime: Processing (P3D) on a virtual X display with Mesa software OpenGL.
#
# Processing must be 4.4+ here: 4.2/4.3 bundle JOGL 2.4, which segfaults while creating its
# first GLX context on Mesa 25 under Xvfb (glXQueryDrawable null dispatch).
FROM ubuntu:24.04

ARG PROCESSING_VERSION=4.4.10
ARG PROCESSING_BUILD=1310
ARG TARGETARCH

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip tini xvfb xauth ffmpeg \
      libgl1 libglx-mesa0 libgl1-mesa-dri libglu1-mesa mesa-utils \
      libxrender1 libxtst6 libxi6 libxrandr2 libxxf86vm1 libxcursor1 libxext6 libxft2 \
      fontconfig fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

# Portable build ships its own JDK, so no separate Java install is needed.
RUN case "${TARGETARCH}" in \
      arm64) PARCH=linux-aarch64 ;; \
      amd64) PARCH=linux-x64 ;; \
      *) echo "unsupported arch ${TARGETARCH}" && exit 1 ;; \
    esac \
 && curl -fsSL -o /tmp/processing.zip "https://github.com/processing/processing4/releases/download/processing-${PROCESSING_BUILD}-${PROCESSING_VERSION}/processing-${PROCESSING_VERSION}-${PARCH}-portable.zip" \
 && unzip -q /tmp/processing.zip -d /opt \
 && rm /tmp/processing.zip \
 && chmod +x /opt/Processing/bin/Processing

# No GPU in the container: Mesa llvmpipe (software) does the rendering.
ENV LIBGL_ALWAYS_SOFTWARE=1
ENV GALLIUM_DRIVER=llvmpipe
ENV XVFB_SCREEN=1920x1080x24

COPY entrypoint.sh /usr/local/bin/oavp-headless
RUN chmod +x /usr/local/bin/oavp-headless

# The repo is mounted at /work (the sketch writes ../tools/webui/* relative to src/).
WORKDIR /work
EXPOSE 6287
# tini as PID 1: xvfb-run waits for a SIGUSR1 from Xvfb that PID 1 would drop, and it forwards
# `docker stop` (SIGTERM) to the whole process group (-g), including the sketch JVM, so the
# graceful shutdown hook runs. Without -g only xvfb-run would see the signal.
ENTRYPOINT ["tini", "-g", "--", "oavp-headless"]
