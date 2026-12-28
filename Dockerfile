# syntax=docker/dockerfile:1

FROM debian:bookworm-slim AS godot-download

ARG GODOT_VERSION=4.8-stable
ARG GODOT_SHA256=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip \
    && rm -rf /var/lib/apt/lists/*

RUN curl -fL "https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip" \
        -o /tmp/godot.zip \
    && echo "${GODOT_SHA256}  /tmp/godot.zip" | sha256sum -c - \
    && unzip -q /tmp/godot.zip -d /tmp/godot

FROM debian:bookworm-slim

ARG GODOT_VERSION=4.8-stable

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY --from=godot-download /tmp/godot/Godot_v${GODOT_VERSION}_linux.x86_64 /usr/local/bin/godot
RUN chmod +x /usr/local/bin/godot

WORKDIR /app
COPY --chown=10001:10001 . /app

ENV HOME=/tmp \
    XDG_CACHE_HOME=/tmp \
    BOOMERANG_PORT=9080

USER 10001
EXPOSE 9080/tcp
STOPSIGNAL SIGTERM

CMD ["godot", "--headless", "--path", "/app", "res://server/server.tscn"]
