# Chat App — MERN Real-Time Chat

A full-stack real-time chat application with JWT authentication, WebSocket messaging and peer-to-peer video calling.

> **Deployment status:** containerized and deployable to a single AWS EC2 instance via Docker Compose + Nginx.
> Live endpoint: `<EC2_PUBLIC_IP>` — fill this in after the first deploy (see [DEPLOYMENT.md](./DEPLOYMENT.md)).

<p align="center">
  <img src="https://img.shields.io/badge/Node.js-339933?style=for-the-badge&logo=nodedotjs&logoColor=white" alt="Node.js">
  <img src="https://img.shields.io/badge/Express-000000?style=for-the-badge&logo=express&logoColor=white" alt="Express">
  <img src="https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB" alt="React">
  <img src="https://img.shields.io/badge/MongoDB-4EA94B?style=for-the-badge&logo=mongodb&logoColor=white" alt="MongoDB">
  <img src="https://img.shields.io/badge/Socket.IO-010101?style=for-the-badge&logo=socketdotio&logoColor=white" alt="Socket.IO">
  <img src="https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white" alt="Docker">
  <img src="https://img.shields.io/badge/Nginx-009639?style=for-the-badge&logo=nginx&logoColor=white" alt="Nginx">
  <img src="https://img.shields.io/badge/AWS%20EC2-FF9900?style=for-the-badge&logo=amazonec2&logoColor=white" alt="AWS EC2">
</p>

## Features

- **JWT authentication** — signup/login/logout with `httpOnly` cookies.
- **Real-time messaging** — Socket.IO rooms keyed by user ID, online-user presence.
- **Video calling** — WebRTC peer connection signalled over the existing socket layer.
- **Image sharing** — uploads streamed through Cloudinary.
- **Profile management** — avatar and account updates, theme switching.
- **Responsive UI** — React + Tailwind + DaisyUI.

## Tech stack

| Layer | Technology |
|---|---|
| Frontend | React 18, Vite 6, Zustand, Tailwind CSS, DaisyUI, Axios, Socket.IO client |
| Backend | Node.js 20, Express 4, Socket.IO 4, JWT, bcryptjs, Multer |
| Database | MongoDB (Atlas) via Mongoose 8 |
| Media | Cloudinary |
| Runtime | Docker, Docker Compose, Nginx reverse proxy |
| Hosting | AWS EC2 (Ubuntu) |

## Architecture

```
                    ┌──────────────────────────────────────────┐
   Browser  ──────► │  EC2 instance (Ubuntu)      :80          │
                    │  ┌────────────────────────────────────┐  │
                    │  │  nginx container                   │  │
                    │  │  · serves React build (SPA)        │  │
                    │  │  · /api/      ──► backend:3000     │  │
                    │  │  · /socket.io/ ─► upgrade (WS)     │  │
                    │  └───────────────┬────────────────────┘  │
                    │                  │ docker network        │
                    │  ┌───────────────▼────────────────────┐  │
                    │  │  backend container (Node/Express)  │  │
                    │  └──────┬────────────────┬────────────┘  │
                    └─────────┼────────────────┼───────────────┘
                              │                │
                       MongoDB Atlas      Cloudinary CDN
```

Only port **80** is published to the host. The backend is not reachable from
outside the Docker network — all traffic is funnelled through Nginx.

## Project structure

```
.
├── backend/
│   ├── src/
│   │   ├── controllers/      # auth + message handlers
│   │   ├── lib/              # db, socket, cloudinary, jwt utils
│   │   ├── middleware/       # protectRoute
│   │   ├── models/           # User, Message
│   │   ├── routes/           # /api/auth, /api/message
│   │   └── index.js          # Express bootstrap
│   ├── Dockerfile
│   └── .env.example
├── frontend/
│   ├── src/
│   │   ├── components/       # chat UI, sidebar, video interface
│   │   ├── pages/            # Login, Signup, Home, Profile, Settings
│   │   └── store/            # Zustand stores (auth, chat, theme, video)
│   ├── Dockerfile            # multi-stage: vite build → nginx
│   └── nginx.conf            # SPA fallback + API/WebSocket proxying
├── deploy/
│   └── setup-ec2.sh          # one-shot EC2 bootstrap
└── docker-compose.yml
```

## Local development

```bash
git clone https://github.com/iamproxman/A-chat-app-using-socket-and-react.git
cd A-chat-app-using-socket-and-react

# backend
cd backend && npm install
cp .env.example .env        # fill in MONGODB_URI, JWT_SECRET, Cloudinary keys
npm run dev                 # http://localhost:3000

# frontend (new terminal)
cd frontend && npm install
npm run dev                 # http://localhost:5173
```

In development the frontend talks to `http://localhost:3000/api` directly and
the backend allows `http://localhost:5173` via CORS.

## Deployment

The application ships as two Docker images behind an Nginx reverse proxy and
runs on a single EC2 instance. Full runbook, including security group rules and
troubleshooting: **[DEPLOYMENT.md](./DEPLOYMENT.md)**.

```bash
docker compose up -d --build
```

## License

MIT — see [LICENSE](./LICENSE).
