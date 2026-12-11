FROM node:22-slim AS builder

COPY . /app/
WORKDIR /app/

RUN buildDeps="ca-certificates patch git make" \
 && apt-get update \
 && apt-get install -y --no-install-recommends $buildDeps \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* \
 && cp jsconfig.json.prod jsconfig.json \
 && mkdir -p /app/src/addons \
 && rm -rf /app/src/addons/* \
 && find /app/ -not -user node -exec chown node:node {} \+ \
 && corepack enable

USER node

ARG MAX_OLD_SPACE_SIZE=16384

RUN NODE_OPTIONS=--max_old_space_size=$MAX_OLD_SPACE_SIZE yarn \
 && NODE_OPTIONS=--max_old_space_size=$MAX_OLD_SPACE_SIZE yarn build \
 && rm -rf /home/node/.cache \
 && rm -rf /home/node/.yarn \
 && rm -rf /home/node/.npm \
 && rm -rf /app/.yarn/cache

FROM node:22-slim

WORKDIR /app/

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && apt-get clean \
 && rm -rf /var/lib/apt/lists/* \
   /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
   /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
   /usr/local/bin/yarn /usr/local/bin/yarnpkg /opt/yarn-*

COPY --from=builder --chown=0:0 /app/build /app/build
COPY --from=builder --chown=0:0 /app/node_modules /app/node_modules
COPY --from=builder --chown=0:0 /app/package.json /app/package.json
COPY --from=builder --chown=0:0 /app/entrypoint.sh /app/entrypoint.sh

ENV NODE_ENV=production \
  HOME=/tmp \
  TMPDIR=/tmp

USER 1000:1000

EXPOSE 3000

ENTRYPOINT ["/app/entrypoint.sh"]
CMD ["node", "build/server.js"]
