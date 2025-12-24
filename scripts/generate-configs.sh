#!/bin/bash
set -e

# Load environment variables from .env file
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Generate OpenProxy configs from templates
echo "Generating OpenProxy configurations..."
envsubst < openproxy/openproxy-1.toml.template > openproxy/openproxy-1.toml
envsubst < openproxy/openproxy-2.toml.template > openproxy/openproxy-2.toml

# Generate Barman configs from templates
echo "Generating Barman configurations..."
envsubst < barman/barman.conf.template > barman/barman.conf
envsubst < barman/barman.pgpass.template > barman/barman.pgpass
chmod 600 barman/barman.pgpass

echo "Configuration files generated successfully!"
