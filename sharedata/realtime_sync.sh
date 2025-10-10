#!/bin/bash
SOURCE="."
DEST="root@110.157.241.3:/root/sharedata"
SSH_PORT="18021"

inotifywait -m -r --format '%w%f' -e create,modify,delete,move "$SOURCE" | while read FILE; do
  rsync -avz --delete -e "ssh -p $SSH_PORT" "$SOURCE" "$DEST"
done
