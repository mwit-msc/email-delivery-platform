FROM --platform=$BUILDPLATFORM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
ARG TARGETOS TARGETARCH
ARG VERSION=development
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w -X main.version=$VERSION" -o /edp ./cmd/edp

FROM alpine:3.23
RUN apk add --no-cache ca-certificates tzdata fontconfig font-liberation poppler-utils tesseract-ocr tesseract-ocr-data-eng tesseract-ocr-data-tha tesseract-ocr-data-osd && addgroup -g 10001 edp && adduser -D -u 10001 -G edp edp

# eMudhra intermediate CA compromise (advisory 2026-10-20): the base image's
# bundle still trusts the leaked intermediates. Take the patched Mozilla bundle
# from a pinned, already-fixed Alpine image. COPY rather than apk/apt so it
# needs no resolver at build time and can't come from a stale cached layer.
COPY --from=alpine:3.23@sha256:21f3e19bafab57a9ff7aa9dd571dac72f868370472c10f450cc0416cc1aca553 /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=build /edp /usr/local/bin/edp
COPY LICENSE /usr/share/licenses/edp/LICENSE
COPY third_party /usr/share/licenses/edp
COPY internal/edp/web/assets/*-OFL.txt /usr/share/licenses/edp/
COPY internal/edp/web/assets/*.ttf /usr/share/fonts/edp/
RUN fc-cache -f
USER 10001:10001
EXPOSE 8080
ENTRYPOINT ["edp"]
CMD ["serve"]
