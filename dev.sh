#!/bin/bash

echo "build all ..." &&
  sudo docker compose -f docker-compose.dev.yml \
    --profile base --profile dev \
    build &&
  echo "up service" &&
  sudo docker compose -f docker-compose.dev.yml up -d --no-build &&
  pushd webui || exit &&
  bun run dev --host 0.0.0.0 --port 3000
popd || exit
