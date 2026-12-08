#!/bin/bash

set -euo pipefail

# Configuration variables
APP_USER="ubuntu"
APP_HOME="/home/ubuntu"
APP_DIR="$APP_HOME/medsecure-aws"
MODEL="llama3.2:latest"
REPO_URL="https://github.com/YOUR_USERNAME/medsecure-aws.git"

# Update package index and install system dependencies
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y \
    curl \
    git \
    python3 \
    python3-venv \
    python3-pip \
    unzip \
    zstd \
    bzip2 \
    ca-certificates

# Install Ollama
echo "Installing Ollama..."
curl -fsSL https://ollama.com/install.sh | bash

# Enable and start Ollama
systemctl enable --now ollama

# Wait for Ollama to become available
echo "Waiting for Ollama..."

for attempt in $(seq 1 60); do
    if curl -fsS http://localhost:11434/api/tags; then
        break
    fi
    sleep 2
done

curl -fsS http://localhost:11434/api/tags

# Download Llama model
echo "Downloading Llama..."
ollama pull "$MODEL"

# Install Goose without interactive configuration
echo "Installing Goose..."

curl -fsSL \
    https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh \
    | CONFIGURE=false GOOSE_BIN_DIR=/usr/local/bin bash

# Clone MedSecure repository
echo "Cloning MedSecure..."

sudo -u "$APP_USER" -H git clone "$REPO_URL" "$APP_DIR"

# Create Python virtual environment
echo "Creating Python environment..."

sudo -u "$APP_USER" -H python3 -m venv \
    "$APP_DIR/application/.venv"

# Install Python dependencies
echo "Installing Python dependencies..."

sudo -u "$APP_USER" -H \
    "$APP_DIR/application/.venv/bin/python" \
    -m pip install \
    -r "$APP_DIR/application/requirements.txt"

# Create Goose configuration directory
mkdir -p "$APP_HOME/.config/goose"

# Configure Goose
echo "Configuring Goose..."

cat > "$APP_HOME/.config/goose/config.yaml" <<EOF
GOOSE_PROVIDER: ollama
GOOSE_MODEL: "$MODEL"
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

# Set ownership and permissions
chown -R "$APP_USER:$APP_USER" "$APP_HOME/.config/goose"
chmod 600 "$APP_HOME/.config/goose/config.yaml"

# Verify installations
echo "Verifying installations..."

ollama --version
ollama list
goose --version

# Verify Python dependencies
sudo -u "$APP_USER" -H \
    "$APP_DIR/application/.venv/bin/python" \
    -c "import mcp, requests, boto3, xmltodict; print('Dependencies verified')"

echo "MedSecure deployment completed successfully."