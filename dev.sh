#!/bin/bash

echo "build all ..." &&
  sudo docker compose -f docker-compose.build.yml \
    --profile base \
    build &&
  sudo docker compose -f docker-compose.build.yml \
    --profile dev \
    build &&
  echo "up service" &&
  sudo docker compose -f docker-compose.dev.yml up -d --no-build --remove-orphans &&
  pushd webui || exit &&
  bun run dev --host 0.0.0.0 --port 3000
popd || exit
