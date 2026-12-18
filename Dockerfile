# Alps webmail, pinned to an upstream release, with one small display patch.
# Build:  docker build -t alps:local .

FROM golang:1.26-alpine AS build
ARG ALPS_REPO=https://github.com/migadu/alps.git
ARG ALPS_VERSION=v1.2.1
ARG ALPS_COMMIT=54e74566258e56ce253ebf3168a3b40b2203691f
ARG IMAGE_VERSION=v1.2.1-ratio.4
RUN apk add --no-cache git
WORKDIR /src
# Clone the release tag and refuse to build if it does not point at the
# commit we reviewed.
RUN git clone --depth 1 --branch "$ALPS_VERSION" "$ALPS_REPO" . \
 && test "$(git rev-parse HEAD)" = "$ALPS_COMMIT"
COPY patches/ /patches/
RUN for p in /patches/*.patch; do git apply --verbose "$p"; done && go test -count=1 -run "^TestRatio" . ./plugins/base
RUN CGO_ENABLED=0 go build -trimpath \
      -ldflags="-s -w -X 'main.version=${IMAGE_VERSION}' -X 'main.commit=${ALPS_COMMIT}'" \
      -o /out/alps ./cmd/alps

FROM alpine:3.23
RUN apk add --no-cache ca-certificates tzdata \
 && addgroup -S -g 10001 alps \
 && adduser -S -D -H -u 10001 -G alps alps
COPY --from=build /out/alps /usr/local/bin/alps
COPY config.toml.tmpl /etc/alps/config.toml.tmpl
COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh
USER 10001:10001
EXPOSE 1323
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:1323/ || exit 1
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
