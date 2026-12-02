# Development image for the Mini Social Network API.
# docker-compose.yml builds this image and runs it next to PostgreSQL.
FROM ruby:3.4.13-slim

# System packages:
#   build-essential - compiles gems with native extensions (e.g. bcrypt)
#   libpq-dev       - PostgreSQL client library used by the pg gem
#   libyaml-dev     - YAML parser used by Rails configuration
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential libpq-dev libyaml-dev && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /rails

# Install gems in their own layer, so they are only reinstalled when the
# Gemfile or Gemfile.lock change (faster rebuilds).
COPY Gemfile Gemfile.lock ./
RUN bundle install

# Copy the application code.
COPY . .

EXPOSE 3000

# 1. Remove a PID file left behind if the container was stopped abruptly.
# 2. Create and migrate the database (and seed it the first time it is created).
# 3. Start the API on all interfaces so it is reachable from outside the container.
CMD ["bash", "-c", "rm -f tmp/pids/server.pid && bin/rails db:prepare && bin/rails server -b 0.0.0.0 -p 3000"]
