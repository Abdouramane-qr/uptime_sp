FROM ghcr.io/cirruslabs/flutter:stable

# Basic tools often needed in dev containers.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       git \
       curl \
       unzip \
       ca-certificates \
       android-sdk-platform-tools \
       postgresql-client \
       docker.io \
       tar \
    && rm -rf /var/lib/apt/lists/*

# Install Supabase CLI (official Linux binary).
RUN set -eux; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in \
      amd64) sb_arch="amd64" ;; \
      arm64) sb_arch="arm64" ;; \
      *) echo "Unsupported architecture: $arch"; exit 1 ;; \
    esac; \
    curl -fsSL "https://github.com/supabase/cli/releases/latest/download/supabase_linux_${sb_arch}.tar.gz" \
      -o /tmp/supabase.tar.gz; \
    tar -xzf /tmp/supabase.tar.gz -C /tmp; \
    install -m 0755 /tmp/supabase /usr/local/bin/supabase; \
    rm -f /tmp/supabase /tmp/supabase.tar.gz

WORKDIR /workspaces
