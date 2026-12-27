# ATLAS 3.O Radio — continuous broadcast starter

This folder contains the self-hosted broadcast engine starter. GitHub Pages is only the listener website; it cannot run the broadcast server.

## Services
- Icecast stream server (mount: /atlas.mp3)
- Liquidsoap playlist automation
- Docker restart policies

## Deployment steps
1. Use an always-on Linux VPS for reliable 24/7 broadcasting. A home PC is suitable only for testing and must stay powered on and connected.
2. Install Docker Engine and Docker Compose on the host.
3. Copy .env.example to .env and replace every placeholder with long, unique passwords. Never commit or share .env.
4. Put only original, public-domain, or explicitly licensed audio in the audio folder.
5. Run docker compose up -d from this folder.
6. Inspect logs with docker compose logs -f.
7. Test the stream at http://YOUR_SERVER_IP:8000/atlas.mp3. Before public launch, configure a domain, HTTPS reverse proxy, firewall, monitoring, backups, and secure the Icecast admin interface.

## Not live yet
No server has been provisioned, no audio has been supplied, and no public stream endpoint or rights clearances exist yet. The stream is not live until deployment and testing are complete. Browser speech synthesis on eva-talk-radio.html is not a server-side continuous broadcast. To air EVA programmes 24/7, create original EVA audio files and add them to the cleared audio library, or connect a licensed server-side TTS service.

Do not use consumer Spotify/YouTube playback as a public radio feed. Commercial music requires appropriate digital broadcast permissions.
