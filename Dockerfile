# syntax=docker/dockerfile:1
ARG VOLTO_VERSION=19.6.1
FROM plone/frontend-builder:${VOLTO_VERSION} AS builder
ARG MAX_OLD_SPACE_SIZE=7168

COPY --chown=node packages/eea-website-frontend /app/packages/eea-website-frontend
COPY --chown=node volto.config.js /app/
COPY --chown=node package.json /app/
COPY --chown=node mrs.developer.json /app/
COPY --chown=node pnpm-workspace.yaml /app/
COPY --chown=node pnpm-lock.yaml /app/
COPY --chown=node .npmrc .pnpmfile.cjs /app/
COPY --chown=node scripts/fetch-core.cjs /app/scripts/fetch-core.cjs
COPY --chown=node entrypoint.sh /app/entrypoint.sh

RUN --mount=type=cache,id=pnpm,target=/app/.pnpm-store,uid=1000 <<EOT
    set -e
    export CI=1
    export NODE_OPTIONS=--max-old-space-size=${MAX_OLD_SPACE_SIZE}
    pnpm develop:core
    pnpm install --frozen-lockfile
    pnpm build:deps
    pnpm build
    pnpm install --prod --frozen-lockfile --ignore-scripts
    pnpm rebuild @sentry/cli
    node packages/eea-website-frontend/scripts/check-server-dependencies.cjs
    test -x node_modules/.bin/sentry-cli
    rm -rf /app/core/.git
EOT

FROM node:24-slim

LABEL maintainer="European Environment Agency <webadmin@eea.europa.eu>" \
      org.label-schema.name="eea-website-frontend" \
      org.label-schema.description="EEA Main Website Volto frontend image." \
      org.label-schema.vendor="European Environment Agency"

WORKDIR /app/core/packages/volto

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* \
   /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
   /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
   /usr/local/bin/yarn /usr/local/bin/yarnpkg /opt/yarn-*

COPY --from=builder --chown=0:0 /app/core /app/core
COPY --from=builder --chown=0:0 /app/packages /app/packages
COPY --from=builder --chown=0:0 /app/node_modules /app/node_modules
COPY --from=builder --chown=0:0 /app/package.json /app/package.json
COPY --from=builder --chown=0:0 /app/volto.config.js /app/volto.config.js
COPY --from=builder --chown=0:0 /app/entrypoint.sh /app/entrypoint.sh

RUN chmod 0755 /app/entrypoint.sh \
 && ln -s core/packages/volto/build /app/build

ENV NODE_ENV=production \
  HOME=/tmp \
  TMPDIR=/tmp

USER 1000:1000

EXPOSE 3000

ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["node", "build/server.js"]
