# syntax=docker/dockerfile:1
# check=error=true

# This Dockerfile is designed for production, not development.

# Make sure RUBY_VERSION matches the Ruby version in .ruby-version
ARG RUBY_VERSION=3.3.3
FROM docker.io/library/ruby:$RUBY_VERSION-slim AS base

# Rails app lives here
WORKDIR /rails

# Install base packages
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
    build-essential \
    curl \
    ghostscript \
    imagemagick \
    libjemalloc2 \
    libpq-dev \
    libsnappy-dev \
    libsnappy1v5 \
    libvips \
    openssh-server \
    tesseract-ocr \
    tesseract-ocr-eng && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

COPY config/image_magick_policy.xml /etc/ImageMagick-6/policy.xml

# Set production environment
ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development"

# Generate SSH host keys and prepare SSH
RUN ssh-keygen -A && \
    mkdir -p /var/run/sshd && \
    echo "root:Docker!" | chpasswd

# Configure SSH to preserve environment variables
RUN echo "PermitUserEnvironment yes" >> /etc/ssh/sshd_config && \
    mkdir -p /root/.ssh && \
    touch /root/.ssh/environment

# Add environment setup to root's profile
RUN echo 'export RAILS_ENV="production"' >> /root/.bashrc && \
    echo 'export BUNDLE_PATH="/usr/local/bundle"' >> /root/.bashrc && \
    echo 'export PATH="/rails/bin:$PATH"' >> /root/.bashrc && \
    echo 'cd /rails' >> /root/.bashrc

COPY azure_sshd_config /etc/ssh/sshd_config

# Throw-away build stage to reduce size of final image
FROM base AS build

# Install packages needed to build gems
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Install application gems
COPY Gemfile Gemfile.lock ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile --gemfile

# Copy application code
COPY . .

# Precompile bootsnap code for faster boot times
RUN bundle exec bootsnap precompile app/ lib/

# Precompiling assets for production without requiring secret RAILS_MASTER_KEY
RUN SECRET_KEY_BASE_DUMMY=1 ./bin/rails assets:precompile

# Final stage for app image
FROM base

# Copy built artifacts: gems, application
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=build /rails /rails

# Ensure proper permissions
RUN chown -R root:root /rails && \
    chmod -R 755 /rails

EXPOSE 80 2222

# Entrypoint prepares the database.
ENTRYPOINT ["/rails/bin/docker-entrypoint"]

CMD ["./bin/thrust", "./bin/rails", "server"]
