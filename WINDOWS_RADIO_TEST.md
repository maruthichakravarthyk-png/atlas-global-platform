# ATLAS 3.O Radio — Free Windows Desktop Test

This is the no-VPS, no-paid-hosting test path. Your Windows desktop will run AzuraCast locally for development. The station will only be reachable from your own computer at first; it will stop when the PC is shut down.

## Official Windows method
AzuraCast documents Windows 10/11 installation through WSL2 and Docker Desktop:
https://azuracast.com/docs/getting-started/installation/windows/

Official Windows requirements for Docker Desktop:
https://docs.docker.com/desktop/setup/install/windows-install/

AzuraCast minimum host resources: 64-bit CPU, 2 GB RAM and 20 GB free disk; recommended for a few hobby stations: 4 CPU cores, 4 GB RAM and 40 GB disk. Docker Desktop's Windows requirements are higher: check the current Docker page before installing.

## Stage 1 — Check this PC before installing anything
On Windows:
1. Press **Windows key + I** → **System** → **About**. Note **Windows edition/version**, **System type** and **Installed RAM**.
2. Press **Ctrl + Shift + Esc** → **Performance**. Note the CPU and Memory values.
3. In Task Manager, open **Performance → CPU** and check whether **Virtualization** says **Enabled**.

Do not install anything until these details are checked. If the computer does not meet Docker Desktop's current requirements, we will use a lighter local test instead.

## Stage 2 — Free local install (only if compatible)
1. Download Docker Desktop from the official Docker page: https://www.docker.com/products/docker-desktop/
2. Install using the WSL 2 backend. Allow the installer to enable WSL2 if prompted, then restart Windows if requested.
3. Start Docker Desktop and wait until it says the engine is running.
4. Install Ubuntu from Microsoft Store if the AzuraCast Windows guide requires it, then open Ubuntu.
5. In the Ubuntu terminal run:
   ```bash
   wsl --set-default-version 2
   ```
   If this command is not recognised inside Ubuntu, close Ubuntu and run it in Windows PowerShell instead.
6. Follow AzuraCast's current Docker install steps from its official documentation: https://azuracast.com/docs/getting-started/installation/docker/
7. When installation completes, open **http://localhost** in the Windows browser and create the local AzuraCast administrator account.

Do not expose this local test to the public internet or configure router port-forwarding.

## Stage 3 — First test
1. Create one station named **ATLAS 3.O Radio**.
2. Use only an original audio test recording or other audio you have permission to broadcast.
3. Test the station's public/listener URL from AzuraCast in a new browser tab on the same PC.
4. Copy the listener URL (not the private source/DJ password) into the station stream field in `radio.html`.
5. Test playback on the ATLAS 3.O Radio page.

## Costs and limits
- AzuraCast is free/open-source software; downloading container images uses internet data.
- Docker Desktop is free under Docker's applicable personal/small-business terms; check its current terms if the use is for a larger organisation.
- No VPS, paid subscription, public broadcasting or music licence is included in this local test.
- A local test is not a 24/7 public station. Public access later requires reliable hosting, bandwidth, security and the relevant music rights.

## Stop / remove the test
When finished, stop the AzuraCast containers from the AzuraCast directory using:
```bash
./docker.sh down
```
Do not delete Docker volumes unless you intentionally want to erase the station database and configuration.
