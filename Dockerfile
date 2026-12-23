FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS base

FROM base AS wine

ARG WINE_VERSION=11.23
ARG WINE_SHA256=ff46fd9db0feeeadef682062eabfece270e3ef5da910a7092725a18505c07ab8

# hadolint ignore=DL3008
RUN apt-get update \
    && apt-get install -y --no-install-recommends xz-utils \
    && rm -rf /var/lib/apt/lists/*

ADD --checksum=sha256:${WINE_SHA256} \
    https://github.com/Kron4ek/Wine-Builds/releases/download/${WINE_VERSION}/wine-${WINE_VERSION}-staging-tkg-amd64-wow64.tar.xz \
    /tmp/wine.tar.xz

# Headers and static libraries are only needed to build Wine apps
RUN mkdir /opt/wine \
    && tar -xJf /tmp/wine.tar.xz -C /opt/wine --strip-components=1 \
    && rm -rf /opt/wine/include \
    && find /opt/wine -name '*.a' -delete

FROM base

# Virtual display and the libraries Wine loads at runtime
# hadolint ignore=DL3008
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates gosu tini xvfb \
        libasound2t64 libdbus-1-3 libegl1 libfontconfig1 libfreetype6 libgl1 libgnutls30t64 libpulse0 \
        libudev1 libvulkan1 libx11-6 libxcomposite1 libxcursor1 libxext6 libxfixes3 libxi6 \
        libxinerama1 libxrandr2 libxrender1 \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -m 1777 /tmp/.X11-unix \
    && mkdir /data

COPY --link --from=wine /opt/wine /opt/wine

# The overrides are needed so Wine uses the DLLs provided by BepInEx instead of its own
ENV PATH=/opt/wine/bin:$PATH \
    WINEPREFIX=/data/wine \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES="winhttp,version=n,b" \
    PUID=1000 \
    PGID=1000

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh

EXPOSE 25565/udp

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
