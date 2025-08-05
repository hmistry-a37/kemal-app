# Multi-stage build for production
FROM crystallang/crystal:1.17.1-alpine as builder

# Install build dependencies
RUN apk add --no-cache --virtual .build-deps \
    build-base \
    git \
    && rm -rf /var/cache/apk/*

# Set working directory
WORKDIR /app

# Copy shard files
COPY shard.yml shard.lock ./

# Install dependencies
RUN shards install --production

# Copy source code
COPY src/ ./src/

# Build the application
RUN crystal build --release --no-debug src/main.cr -o kemal-api

# Production stage
FROM alpine:3.19

# Install runtime dependencies
RUN apk add --no-cache \
    ca-certificates \
    curl \
    && rm -rf /var/cache/apk/*

# Create non-root user
RUN addgroup -g 1001 -S kemal && \
    adduser -u 1001 -S kemal -G kemal

# Set working directory
WORKDIR /app

# Copy binary from builder stage
COPY --from=builder /app/kemal-api /app/kemal-api

# Change ownership to non-root user
RUN chown -R kemal:kemal /app

# Switch to non-root user
USER kemal

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:3000/health || exit 1

# Run the application
CMD ["./kemal-api"] 