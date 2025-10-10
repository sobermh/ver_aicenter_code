#!/bin/bash
SOURCE="."
DEST="root@192.168.11.47:/root/sharedata"

inotifywait -m -r --format '%w%f' -e create,modify,delete,move "$SOURCE" | while read FILE; do
  rsync -avz --delete "$SOURCE" "$DEST"
done
