# Development image: gems are installed at build time, the source is bind-mounted by compose.yaml.
FROM docker.io/library/ruby:3.4.13-slim

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential curl git libpq-dev libyaml-dev postgresql-client && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives

# Non-root user (uid 1000). /app/storage is created here so the named storage volume inherits its ownership.
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash && \
    mkdir -p /app/storage /app/log /app/tmp && \
    chown -R rails:rails /app /usr/local/bundle

WORKDIR /app
USER 1000:1000

ENV RAILS_ENV=development \
    BUNDLE_PATH=/usr/local/bundle

COPY --chown=rails:rails Gemfile Gemfile.lock .ruby-version ./
RUN bundle install

ENTRYPOINT ["/app/bin/docker-entrypoint"]
EXPOSE 3000
CMD ["bin/rails", "server", "-b", "0.0.0.0", "-p", "3000"]
