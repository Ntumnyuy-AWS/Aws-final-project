
#!/bin/bash

set -e

IMAGE_NAME="$1"

if [ -z "$IMAGE_NAME" ]; then
    echo "No Docker image version supplied"
    exit 1
fi

cd /home/ubuntu

export IMAGE="nsairun/myapp:${IMAGE_NAME}"

echo "Pulling Docker image: $IMAGE"

docker compose pull

echo "Starting application..."

docker compose up -d

echo "Deployment completed successfully!"
docker ps
