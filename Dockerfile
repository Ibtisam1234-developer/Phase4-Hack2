# Task: T008 | Spec: US-02, sp.plan.md §4.2
# Multi-stage Dockerfile for Next.js frontend

# Stage 1: Dependencies - Install only production dependencies
FROM node:20-alpine AS deps

WORKDIR /app

# Install dependencies based on the preferred package manager
COPY package.json package-lock.json* ./
RUN npm ci --only=production && npm cache clean --force

# Stage 2: Builder - Build the Next.js application
FROM node:20-alpine AS builder

WORKDIR /app

# Copy dependencies from deps stage
COPY --from=deps /app/node_modules ./node_modules
COPY package.json package-lock.json* ./

# Install all dependencies (including devDependencies for build)
RUN npm ci && npm cache clean --force

# Copy application source
COPY . .

# Build Next.js application with standalone output
# This creates a minimal production build in .next/standalone/
RUN npm run build

# Stage 3: Runner - Minimal production image
FROM node:20-alpine AS runner

WORKDIR /app

# Create non-root user with UID 1001
RUN addgroup --system --gid 1001 nodejs && \
    adduser --system --uid 1001 nextjs

# Set environment to production
ENV NODE_ENV=production

# Copy standalone output from builder
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/public ./public

# Switch to non-root user
USER nextjs

# Expose Next.js port
EXPOSE 3000

# Set default API URL (can be overridden at runtime)
ENV NEXT_PUBLIC_API_URL=http://localhost:8000

# Health check on root endpoint
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:3000/ || exit 1

# Run Next.js standalone server
CMD ["node", "server.js"]
