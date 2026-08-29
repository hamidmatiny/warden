FROM node:22-bookworm-slim AS frontend

WORKDIR /src/frontend

COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci

COPY frontend/ ./
ENV VITE_USE_MSW=false
ENV VITE_API_BASE_URL=
RUN npm run build

FROM ruby:3.3.5-bookworm

WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        libpq-dev \
    && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock* ./
RUN bundle install

COPY . .
COPY --from=frontend /src/public/spa /app/public/spa

RUN chmod +x bin/docker-entrypoint bin/rails bin/rake bin/setup

EXPOSE 9400

CMD ["bin/docker-entrypoint", "web"]
