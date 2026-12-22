# syntax=docker/dockerfile:1

FROM ghcr.io/linuxserver/baseimage-alpine:3.23

# set version label
ARG BUILD_DATE
ARG VERSION
ARG AUDIOBOOKSHELF_RELEASE
LABEL build_version="Linuxserver.io version:- ${VERSION} Build-date:- ${BUILD_DATE}"
LABEL maintainer="TODO"

# global environment settings
ENV FFMPEG_ARCH="linux-64" \
  NUSQLITE3_ARCH="x64"

RUN \
  echo "**** install build packages ****" && \
  apk add --no-cache --virtual=build-dependencies \
    build-base \
    npm \
    python3 && \
  echo "**** install runtime packages ****" && \
  apk add --no-cache \
    nodejs && \
  echo "**** install audiobookshelf ****" && \
  if [ -z ${AUDIOBOOKSHELF_RELEASE+x} ]; then \
    AUDIOBOOKSHELF_RELEASE=$(curl -sX GET "https://api.github.com/repos/advplyr/audiobookshelf/releases/latest" \
    | jq -r '.tag_name'); \
  fi && \
  curl -fLo \
    /tmp/audiobookshelf.tar.gz \
    "https://github.com/advplyr/audiobookshelf/archive/${AUDIOBOOKSHELF_RELEASE}.tar.gz" && \
  mkdir -p \
    /app/audiobookshelf && \
  tar xf \
    /tmp/audiobookshelf.tar.gz -C \
    /app/audiobookshelf --strip-components=1 && \
  cd /app/audiobookshelf && \
  node scripts/fetch-client-react-runtime.js --out /app/audiobookshelf/client-react && \
  npm ci --include=dev --ignore-scripts && \
  npm run build:server && \
  npm ci --omit=dev && \
  echo "**** install nunicode ****" && \
  curl -fLo \
    /tmp/nunicode.zip \
    "https://github.com/mikiher/nunicode-sqlite/releases/download/v1.2/libnusqlite3-linux-musl-${NUSQLITE3_ARCH}.zip" && \
  unzip /tmp/nunicode.zip -d /usr/local/lib/nusqlite3 && \
  echo "1.2" > /usr/local/lib/nusqlite3/libnusqlite3.so.ver && \
  echo "**** install ffmpeg ****" && \
  for BIN in ffmpeg ffprobe; do \
    curl -fLo \
      /tmp/${BIN}.zip \
      "https://github.com/ffbinaries/ffbinaries-prebuilt/releases/download/v5.1/${BIN}-5.1-${FFMPEG_ARCH}.zip" && \
    unzip /tmp/${BIN}.zip ${BIN} -d /usr/local/bin && \
    chmod +x /usr/local/bin/${BIN} || exit 1; \
  done && \
  printf "Linuxserver.io version: ${VERSION}\nBuild-date: ${BUILD_DATE}" > /build_version && \
  echo "**** cleanup ****" && \
  apk del --purge \
    build-dependencies && \
  rm -rf \
    /tmp/* \
    $HOME/.cache \
    $HOME/.npm

# environment settings
ENV NODE_ENV="production" \
  PORT="13378" \
  SOURCE="docker" \
  CONFIG_PATH="/config" \
  METADATA_PATH="/metadata" \
  REACT_CLIENT_PATH="/app/audiobookshelf/client-react" \
  FFMPEG_PATH="/usr/local/bin/ffmpeg" \
  FFPROBE_PATH="/usr/local/bin/ffprobe" \
  NUSQLITE3_DIR="/usr/local/lib/nusqlite3" \
  NUSQLITE3_PATH="/usr/local/lib/nusqlite3/libnusqlite3.so"

# copy local files
COPY root/ /

# ports and volumes
EXPOSE 13378
VOLUME /config /metadata
