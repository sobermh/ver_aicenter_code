#!/bin/bash

echo 'build web ui ...' &&
  pushd && cd webui && bun run build && popd &&
  echo 'build docker ...' &&
  sudo docker compose -f docker-compose.build.yml \
    --profile export \
    build &&
  echo 'save ai-taskserver ...' &&
  sudo docker save -o ~/Projects/DockerImages/ai-taskserver ai-taskserver &&
  echo 'save ai-webserver ...' &&
  sudo docker save -o ~/Projects/DockerImages/ai-webserver ai-webserver &&
  echo 'all is done!'
