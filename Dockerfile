# Next.js website for Cloud Run (me-central2)
# Requires `output: "standalone"` in next.config.ts.
#
# Build:
#   docker build \
#     --build-arg API_BASE_URL=https://api.your-domain.sa \
#     --build-arg NEXT_PUBLIC_MOYASAR_SAMSUNG_PAY_SERVICE_ID= \
#     -t next-taqeemak-website .

# ---------- base ----------
FROM node:22-slim AS base
ENV NEXT_TELEMETRY_DISABLED=1
# pnpm version comes from "packageManager" in package.json
RUN corepack enable
WORKDIR /app

# ---------- deps: install inside Linux so sharp gets the right binaries ----------
FROM base AS deps
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

# ---------- builder ----------
FROM base AS builder
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# next.config.ts reads these at BUILD time (rewrites + image hosts),
# and NEXT_PUBLIC_* values are inlined into the client bundle.
ARG API_BASE_URL
ARG NEXT_PUBLIC_MOYASAR_SAMSUNG_PAY_SERVICE_ID=""
ENV API_BASE_URL=${API_BASE_URL} \
    NEXT_PUBLIC_MOYASAR_SAMSUNG_PAY_SERVICE_ID=${NEXT_PUBLIC_MOYASAR_SAMSUNG_PAY_SERVICE_ID}

RUN test -n "$API_BASE_URL" || (echo "ERROR: --build-arg API_BASE_URL is required" && exit 1)
RUN pnpm build

# ---------- runner ----------
FROM node:22-slim AS runner
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=8080 \
    HOSTNAME=0.0.0.0

# Standalone output contains server.js plus only the node_modules it needs
COPY --from=builder --chown=node:node /app/public ./public
COPY --from=builder --chown=node:node /app/.next/standalone ./
COPY --from=builder --chown=node:node /app/.next/static ./.next/static

# Run as the non-root "node" user that ships with the image
USER node

EXPOSE 8080
CMD ["node", "server.js"]
