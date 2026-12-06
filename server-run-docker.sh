#!/bin/bash
#
. ./env.sh

if [[ $PWD != $HOME* && $(whoami) != "root" ]]; then
    echo "Error: Current directory is outside $HOME"
    exit 1
fi

# run the docker image
# Use a fixed container name so a leftover container from a cancelled run is
# removed before starting a new one. When a job is cancelled, the runner kills
# the docker client but not the container, which would keep building and hold
# the bitbake server lock in the shared build directory.
docker rm -f meta-swift-examples-build >/dev/null 2>&1 || true
docker run -i --rm --name meta-swift-examples-build \
  --volume ${HOME}:${HOME} \
  --device /dev/net/tun \
  --cap-add=NET_ADMIN \
    "${IMAGE_TAG}" \
    "$@"
