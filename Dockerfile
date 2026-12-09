# syntax=docker/dockerfile:1
# Rolling inside the Mattermost 12 line: upstream publishes no `12` tag (only exact `12.x.y`, and
# `release-12`, which is a branch build of unreleased code), so the scheduled build in
# .github/workflows/publish.yml resolves the newest stable 12.x.y on Docker Hub, passes it as
# MATTERMOST_TAG, and pushes ghcr.io/bon5co/mattermost-railway:12.
# The default below is the line, not a tag that exists: build through CI, or pass the arg.
ARG MATTERMOST_TAG=12

FROM alpine:3.22 AS tools
RUN apk add --no-cache busybox-static

# upstream: mattermost/mattermost
FROM mattermost/mattermost-team-edition:${MATTERMOST_TAG}

ARG MATTERMOST_TAG
LABEL org.opencontainers.image.source="https://github.com/bon5co/mattermost-railway" \
      io.bon5co.mattermost.upstream-tag="${MATTERMOST_TAG}"

# The upstream image ships no shell at all (only the server binary and mmctl),
# so the boot logic below needs one. BusyBox also supplies "su", which is how
# the server drops back to uid 2000 after the entrypoint has repaired the
# ownership of Railway's root-owned volume mount.
COPY --from=tools /bin/busybox.static /bin/busybox
COPY railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh

USER root
RUN ["/bin/busybox", "sh", "-c", "\
  /bin/busybox --install -s /bin && \
  chmod +x /usr/local/bin/railway-entrypoint.sh && \
  test -x /mattermost/bin/mmctl"]

ENTRYPOINT ["/bin/sh", "/usr/local/bin/railway-entrypoint.sh"]
