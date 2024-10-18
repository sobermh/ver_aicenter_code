#!/bin/bash

echo "build all ..." &&
  sudo docker compose -f docker-compose.dev.yml \
    --profile base --profile dev \
    build &&
  echo "up service" &&
  sudo docker compose -f docker-compose.dev.yml up -d --no-build &&
  echo "log webserver: sudo docker logs ai_webserver_dev -f" &&
  echo "log taskserver: sudo docker logs ai_taskserver_dev -f" &&
  echo "log taskserver api: sudo docker logs ai_taskserver_api_dev -f" &&
  echo "run webui dev: cd webui && bun run dev --host 0.0.0.0 --port 3000"
