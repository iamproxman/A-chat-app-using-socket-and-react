#!/usr/bin/env bash
# deploy/setup-ec2.sh
# One-shot bootstrap for a fresh Ubuntu 22.04/24.04 EC2 instance.
# Run as a normal user with sudo rights:  bash deploy/setup-ec2.sh

set -euo pipefail

echo "==> Installing Docker Engine, Compose v2 and git"
sudo apt-get update -y
sudo apt-get install -y ca-certificates curl gnupg git

if ! command -v docker >/dev/null 2>&1; then
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  sudo chmod a+r /etc/apt/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
  sudo apt-get update -y
  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
fi

echo "==> Enabling the Docker daemon at boot"
sudo systemctl enable --now docker

echo "==> Adding $USER to the docker group"
sudo usermod -aG docker "$USER"

echo "==> Configuring host firewall (ufw)"
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

echo
echo "Done. Log out and back in (or run 'newgrp docker'), then:"
echo "  cp backend/.env.example backend/.env && nano backend/.env"
echo "  docker compose up -d --build"
