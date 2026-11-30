# Deployment — AWS EC2

Production runbook for deploying this application to a single Ubuntu EC2
instance using Docker Compose and an Nginx reverse proxy.

## 1. Infrastructure

| Item | Value |
|---|---|
| Instance type | `t3.micro` (free tier) |
| AMI | Ubuntu Server 22.04 LTS or 24.04 LTS, x86_64 |
| Storage | 8–16 GiB gp3 |
| Key pair | `.pem`, created at launch |

**Security group (inbound)**

| Port | Protocol | Source | Purpose |
|---|---|---|---|
| 22 | TCP | your IP/32 | SSH |
| 80 | TCP | 0.0.0.0/0 | HTTP |
| 443 | TCP | 0.0.0.0/0 | HTTPS (if you add TLS) |

Port 3000 is **never** opened. The backend is only reachable on the internal
Docker network.

## 2. Connect

```bash
chmod 400 ~/chat-key.pem
ssh -i ~/chat-key.pem ubuntu@<EC2_PUBLIC_IP>
```

## 3. Bootstrap the host

```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-compose-v2 git
sudo usermod -aG docker $USER
newgrp docker          # or log out and back in
```

Or run the bundled script:

```bash
bash deploy/setup-ec2.sh
```

## 4. Get the code and configure the environment

```bash
git clone https://github.com/iamproxman/A-chat-app-using-socket-and-react.git chat_app
cd chat_app
cp backend/.env.example backend/.env
nano backend/.env
```

Required values:

```env
NODE_ENV=production
PORT=3000
MONGODB_URI=mongodb+srv://...
JWT_SECRET=<openssl rand -hex 32>
CLOUDINARY_CLOUD_NAME=...
CLOUDINARY_API_KEY=...
CLOUDINARY_API_SECRET=...
CLIENT_URL=http://<EC2_PUBLIC_IP>
```

`CLIENT_URL` drives the CORS allow-list. It must exactly match the origin the
browser uses — scheme included, no trailing slash.

## 5. MongoDB Atlas access

Atlas **Network Access** → add the EC2 public IP, or `0.0.0.0/0` for testing.
For a stable IP attach an Elastic IP; a stopped/restarted instance gets a new
one and silently breaks the database connection.

## 6. Start

```bash
docker compose up -d --build
docker compose ps
docker compose logs -f backend
```

Verify:

```bash
curl -s http://localhost/api/health
curl -s -o /dev/null -w '%{http_code}\n' http://localhost/
```

Open `http://<EC2_PUBLIC_IP>` in a browser. Register two accounts in two
browsers (or one incognito) to confirm the WebSocket layer.

## 7. Redeploy after a code change

```bash
git pull
docker compose up -d --build
```

## Troubleshooting

**502 Bad Gateway** — backend container is down or still booting. Check
`docker compose logs backend`. Most often `MONGODB_URI` is wrong or the Atlas IP
allow-list does not include the instance.

**Socket.IO falls back to long-polling / messages do not appear live** — the
`/socket.io/` location must forward the `Upgrade` and `Connection` headers. See
`frontend/nginx.conf`.

**CORS error in the browser console** — `CLIENT_URL` does not match the address
bar exactly. Update `backend/.env` and restart:

```bash
docker compose up -d --force-recreate backend
```

**Container exits immediately** — inspect with
`docker compose logs --tail=50 backend`; a missing env var throws at startup.

**Disk full during build** — `docker system prune -af` then rebuild.

## Hardening checklist

- [ ] Bind SSH to your IP only.
- [ ] Add a domain and a Let's Encrypt certificate (`certbot`, or Caddy/Traefik in front).
- [ ] Set `NODE_ENV=production` and a 32+ byte `JWT_SECRET` (rotation invalidates old sessions).
- [ ] Restrict the Atlas allow-list to the instance IP.
- [ ] Enable EC2 automatic snapshots / attach an Elastic IP.
- [ ] `docker compose logs` shipped to CloudWatch if you want them off-box.
