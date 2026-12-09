#!/bin/bash

set -euo pipefail

APP_DIR="/home/ubuntu/medsecure-aws"

apt-get update
apt-get install -y curl git python3 python3-venv unzip zstd bzip2 ca-certificates

curl -fsSL https://ollama.com/install.sh | bash

systemctl enable --now ollama

ollama pull llama3.2

curl -fsSL https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh | CONFIGURE=false GOOSE_BIN_DIR=/usr/local/bin bash

sudo -u ubuntu -H git clone https://github.com/Zaid748-collab/medsecure-aws.git "$APP_DIR"

cd "$APP_DIR/application"

sudo -u ubuntu python3 -m venv .venv

sudo -u ubuntu .venv/bin/python -m pip install -r requirements.txt

mkdir -p /home/ubuntu/.config/goose

cat > /home/ubuntu/.config/goose/config.yaml <<EOF
GOOSE_PROVIDER: ollama
GOOSE_MODEL: llama3.2:latest
OLLAMA_HOST: "http://localhost:11434"
GOOSE_MODE: approve

extensions:
  med-secure-mcp:
    name: med-secure-mcp
    description: Medical research retrieval and storage
    type: stdio
    enabled: true
    cmd: "$APP_DIR/application/.venv/bin/python"
    args:
      - "$APP_DIR/application/server.py"
    timeout: 300
    envs: {}
    env_keys: []
EOF

chown -R ubuntu:ubuntu /home/ubuntu/.config/goose

chmod 600 /home/ubuntu/.config/goose/config.yaml

echo "Deployment complete"