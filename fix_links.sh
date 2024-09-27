#!/bin/bash

if [ ! -d ".svelte-kit" ]; then
  mkdir .svelte-kit
fi

pushd webui >/dev/null || {
  echo "Failed to change directory to webui"
  exit 1
}

if [ ! -L ".svelte-kit" ]; then
  rm -fr .svelte-kit
  ln -s ../.svelte-kit .svelte-kit
  echo "Symlink created: .svelte-kit"
fi

if [ ! -L "node_modules" ]; then
  rm -fr node_modules
  ln -s ../node_modules node_modules
  echo "Symlink created: node_modules"
fi

popd >/dev/null || {
  echo "Failed to return to original directory"
  exit 1
}
