#!/usr/bin/env bash
set -euo pipefail

################################
# Logging helpers
################################
log() {
  echo "[ $(date '+%Y-%m-%d %H:%M:%S') ] $1"
}

error_exit() {
  log "ERROR: $1"
  exit 1
}

################################
# Validate environment variables
################################
if [[ -z "${S3_BUCKET:-}" ]]; then
  error_exit "Environment variable S3_BUCKET is not set"
fi

log "Using S3 bucket: $S3_BUCKET"
log "Starting external package installation and upload process..."

################################
# Update system & install Python
################################
log "Updating system packages..."
sudo apt-get update -y

log "Installing dependencies..."
sudo apt-get install -y software-properties-common zip jq

log "Adding deadsnakes PPA..."
sudo add-apt-repository -y ppa:deadsnakes/ppa
sudo apt-get update -y

log "Installing Python 3.11..."
sudo apt-get install -y python3.11 python3.11-distutils python3.11-venv

curl -sS https://bootstrap.pypa.io/get-pip.py | sudo python3.11

python3.11 --version
pip3.11 --version

################################
# Build layer
################################
rm -rf python
mkdir -p python

log "Installing dynamo-pandas..."
python3.11 -m pip install \
  --platform manylinux2014_x86_64 \
  --only-binary=:all: \
  --no-deps \
  dynamo-pandas \
  -t python/

ls -la python/

log "Creating ZIP archive..."
cd python
zip -r ../dynamo_pandas_layer.zip .
cd ..

################################
# Upload to S3
################################
log "Uploading to s3://$S3_BUCKET/lib/"
aws s3 cp dynamo_pandas_layer.zip s3://$S3_BUCKET/lib/

log "Upload successful ✅"
