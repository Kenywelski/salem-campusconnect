# Stage 1: Build Flutter Web release bundle using official Flutter stable SDK
FROM debian:bookworm-slim AS build

ARG BASE_URL=http://127.0.0.1:8000/api/v1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        unzip \
        xz-utils \
    && rm -rf /var/lib/apt/lists/* \
    && git clone --depth 1 --branch stable https://github.com/flutter/flutter.git /opt/flutter \
    && git config --global --add safe.directory '*'

ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

RUN flutter --disable-analytics \
    && flutter config --no-cli-animations --enable-web \
    && flutter precache --web

WORKDIR /app

COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .
RUN flutter build web --release --dart-define=BASE_URL=${BASE_URL}

# Stage 2: Serve static SPA with Nginx (listens on Railway's $PORT)
FROM nginx:1.27-alpine

ENV PORT=8080

COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 8080
