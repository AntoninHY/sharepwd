# SharePwd.io — Burn After Reading
# Zero-knowledge secret sharing. Client-side AES-256-GCM encryption, secrets self-destruct after viewing.
# Copyright (c) 2025-2026 Antonin HILY — CTO, Jizo AI

FROM node:22-alpine AS base

# Dev stage
FROM base AS dev
WORKDIR /app
ARG NEXT_PUBLIC_UMAMI_WEBSITE_ID
ENV NEXT_PUBLIC_UMAMI_WEBSITE_ID=$NEXT_PUBLIC_UMAMI_WEBSITE_ID
# package-lock.json is committed and npm ci is used on purpose: an install
# resolving the semver ranges afresh on every build silently changed the
# framework version between two rebuilds and brought back a redirect bug that
# had already been fixed. Dependency bumps are a deliberate act: update the
# lockfile in a commit of its own.
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
ARG NEXT_PUBLIC_API_URL=https://sharepwd.io
ENV NEXT_PUBLIC_API_URL=$NEXT_PUBLIC_API_URL
ARG NEXT_PUBLIC_APP_URL=https://sharepwd.io
ENV NEXT_PUBLIC_APP_URL=$NEXT_PUBLIC_APP_URL
CMD ["npm", "run", "dev"]

# Build stage
FROM base AS builder
WORKDIR /app
ARG NEXT_PUBLIC_UMAMI_WEBSITE_ID
ENV NEXT_PUBLIC_UMAMI_WEBSITE_ID=$NEXT_PUBLIC_UMAMI_WEBSITE_ID
# package-lock.json is committed and npm ci is used on purpose: an install
# resolving the semver ranges afresh on every build silently changed the
# framework version between two rebuilds and brought back a redirect bug that
# had already been fixed. Dependency bumps are a deliberate act: update the
# lockfile in a commit of its own.
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
ARG NEXT_PUBLIC_API_URL=https://sharepwd.io
ENV NEXT_PUBLIC_API_URL=$NEXT_PUBLIC_API_URL
ARG NEXT_PUBLIC_APP_URL=https://sharepwd.io
ENV NEXT_PUBLIC_APP_URL=$NEXT_PUBLIC_APP_URL
RUN npm run build

# Production stage
FROM base AS production
WORKDIR /app
ENV NODE_ENV=production
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public
EXPOSE 3000
USER node
CMD ["node", "server.js"]
