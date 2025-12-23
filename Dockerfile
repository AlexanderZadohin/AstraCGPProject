# Самая свежая Astra Linux UBI для ALSE 1.8 — тег latest :contentReference[oaicite:1]{index=1}
ARG BASE_IMAGE=registry.astralinux.ru/library/astra/ubi18:latest
FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive

# Чтобы deb-пакеты не пытались стартовать сервисы во время docker build
RUN set -eux; \
  printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; \
  chmod +x /usr/sbin/policy-rc.d

RUN set -eux; \
  apt-get update; \
  apt-get install -y --no-install-recommends \
    ca-certificates tzdata procps netcat-openbsd \
  ; \
  rm -rf /var/lib/apt/lists/*

# Ваш deb должен лежать в dist/
ARG CGP_DEB=CGatePro-Linux_6.5-3_amd64.deb
COPY dist/${CGP_DEB} /tmp/${CGP_DEB}

# Устанавливаем CommuniGate Pro из .deb
RUN set -eux; \
  test -f /tmp/${CGP_DEB}; \
  dpkg -i /tmp/${CGP_DEB} || true; \
  apt-get update; \
  apt-get -f install -y; \
  rm -rf /var/lib/apt/lists/* /tmp/${CGP_DEB}

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# 8010 WebAdmin по умолчанию, 9010 — TLS WebAdmin :contentReference[oaicite:2]{index=2}
EXPOSE 25 110 143 587 993 995 8010 9010

ENTRYPOINT ["/entrypoint.sh"]
