#!/bin/bash

echo 'build node base ...' &&
  sudo docker compose -f docker-compose.build.yml \
    --profile export \
    build &&
  echo 'all is done!'
