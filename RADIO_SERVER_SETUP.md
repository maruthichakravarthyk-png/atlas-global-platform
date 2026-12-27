# ATLAS 3.O Radio — Streaming Server Setup

## Current status
The website player and station selector are in the repository. This guide prepares the production streaming server. The server is **not deployed yet**: it requires a separate Linux VPS or an always-on Linux computer with administrator access. GitHub Pages/Cloudflare Pages host static website files; they do not run the radio streaming server.

## Recommended engine
Use **AzuraCast** (self-hosted web-radio management software) with its built-in broadcasting stack. It is free/open-source software, but the server, bandwidth, domain/DNS and any music rights may cost money.

Official documentation:
- Requirements: https://azuracast.com/docs/getting-started/requirements/
- Docker installation: https://azuracast.com/docs/getting-started/installation/docker/
- General installation: https://azuracast.com/docs/getting-started/installation/

## Server sizing
AzuraCast currently lists a minimum of 2 GB RAM and 20 GB storage; its recommended hobby setup is 4 CPU cores, 4 GB RAM and 40 GB storage. Start with one station and add separate stations only after testing. Choose a 64-bit x86_64/amd64 or ARM64 server running a supported Linux distribution (the project recommends current Ubuntu or Debian LTS).

## Installation (run on the new server, not in Cloudflare Pages)
After a VPS is deliberately provisioned and SSH administrator access is available:

```bash
sudo mkdir -p /var/azuracast
cd /var/azuracast
sudo curl -fsSL https://raw.githubusercontent.com/AzuraCast/AzuraCast/main/docker.sh -o docker.sh
sudo chmod a+x docker.sh
sudo ./docker.sh install
```

Follow the installer's prompts. Then open the server's own web address and create the AzuraCast administrator account. Use a unique password and keep it private. Do not put passwords, API keys, SSH keys or stream source passwords in this Git repository.

## First station configuration
1. Create one station named **ATLAS 3.O Radio** in AzuraCast.
2. Create a mount point and note the public listener URL shown by AzuraCast.
3. Configure station automation or live DJ input only with original audio or content for which ATLAS 3.O has documented broadcast rights.
4. Test the public listener URL in a browser and on a mobile device.
5. Paste the verified public listener URL into the matching station field under **Station stream setup** on `radio.html`. The current page saves that URL in the visitor's browser only; it is a temporary front-end setting, not central administration.
6. For production, move stream URLs into a controlled site configuration and provide a proper owner-only settings interface. Do not expose source credentials to listeners.

## Network and Cloudflare
AzuraCast needs its own reachable server and streaming ports. Cloudflare's normal proxy does not proxy arbitrary radio streaming ports; use the server's direct stream hostname/IP for the listener stream, or a separately configured compatible proxy/CDN. Keep the website on Cloudflare Pages if desired, but do not assume Pages runs the audio server.

## Launch checklist
- [ ] VPS or always-on server provisioned and paid for by owner
- [ ] SSH administrator access available
- [ ] AzuraCast installed and administrator account secured
- [ ] Public mount-point URL tested
- [ ] Website player connected to that public URL
- [ ] Original/licensed audio loaded and tested
- [ ] Backup, updates, monitoring and bandwidth limits reviewed

## Important rights and launch conditions
AzuraCast does not obtain music licences for the station. Do not stream commercial recordings until the relevant recording and musical-work rights are cleared for online broadcasting in the territories served. A terrestrial radio licence is not automatically an online-streaming licence.

**No server has been purchased, no external service has been signed up for, and no broadcast is live as a result of this repository change.**
