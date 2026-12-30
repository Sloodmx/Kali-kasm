# Kali Kasm

Custom **Kali Linux rolling desktop** image for [Kasm Workspaces](https://kasm.com), built on top of
`kasmweb/kali-rolling-desktop:1.19.0-rolling-weekly` and preloaded with pentest tools, a tuned Zsh shell
and a custom wallpaper.

The image is rebuilt automatically by GitHub Actions and published to GHCR:

```
ghcr.io/sloodmx/kali-custom:latest
```

## What's inside

**Networking & system utilities**
`iputils-ping`, `iproute2`, `net-tools`, `dnsutils`, `whois`, `traceroute`, `netcat-openbsd`, `socat`,
`tcpdump`, `curl`, `wget`, `jq`, `htop`, `tmux`, `fzf`, `xclip`, `unzip`, `git`, `vim`, `nano`

**Recon & scanning**
`nmap`, `amass`, `recon-ng`, `nuclei`, `bbot` (installed with pipx)

**Web**
`gobuster`, `ffuf`, `wfuzz`, `dirsearch`, `sqlmap`

**Active Directory / Windows**
`netexec`, `evil-winrm`, `python3-impacket`

**Password cracking & exploitation**
`hashcat` (with `pocl-opencl-icd` for CPU cracking), `exploitdb` (searchsploit), `pwntools`

**Python**
`python3-pip`, `pipx`, `python3-dev`, `python3-scapy`, `python3-unicorn`, `python3-xmltodict`, `python3-pwntools`, plus build tools
(`build-essential`, `cmake`, `pkg-config`, `libffi-dev`)

**Wordlists**
`wordlists` (rockyou, etc.) and [SecLists](https://github.com/danielmiessler/SecLists) in `/usr/share/seclists`

## Shell & desktop tweaks

- Zsh as the default interactive shell, with Oh-My-Zsh and `zsh-autosuggestions`
- Kali-style two-line prompt
- Aliases: `ll`, `ports` (`ss -tulpn`), `myip`, `cls`, colored `grep`
- 10,000-line shared history with duplicates ignored
- `.vimrc` with line numbers, syntax highlighting and mouse support
- Custom wallpaper copied to `~/Downloads/wallpaper.jpg`
- The "Root Terminal Emulator" launcher is removed from the XFCE panel

## Usage

### In Kasm Workspaces

1. Go to **Admin → Workspaces → Add Workspace**.
2. Set **Workspace Type** to `Container`.
3. Set **Docker Image** to `ghcr.io/sloodmx/kali-custom:latest`.
4. Give it enough resources (at least 2 cores and 4 GB RAM is recommended) and save.

If the GHCR package is private, add registry credentials in the workspace's
**Docker Registry** settings.

### Standalone (without Kasm)

```bash
docker run --rm -it --shm-size=512m -p 6901:6901 -e VNC_PW=password \
  ghcr.io/sloodmx/kali-custom:latest
```

Then open `https://localhost:6901` and log in as `kasm_user` with the password you set.

### Build locally

```bash
git clone https://github.com/Sloodmx/kali-kasm.git
cd kali-kasm
docker build -t kali-custom .
```

## CI/CD

The `Build and Push Docker Image` workflow (`.github/workflows/docker-publish.yml`) runs:

- on every push to `main` / `master`
- on pull requests (build only, nothing is pushed), so a broken Dockerfile is caught before merging
- manually (`workflow_dispatch`)
- every Monday at 04:00 UTC, so the image picks up the latest Kali packages, Kasm base image and SecLists

Images are pushed to GHCR with these tags:

| Tag | Example | Use |
|---|---|---|
| `latest` | `kali-custom:latest` | Always the newest build of `main` |
| date | `kali-custom:2026-12-04` | Roll back to a specific weekly build |
| commit | `kali-custom:sha-d170d4d` | Exact image for a given commit |

If a weekly Kali update breaks a tool, point the Kasm workspace to the previous date tag.

After each push, the image is scanned with [Trivy](https://github.com/aquasecurity/trivy) for fixable
HIGH/CRITICAL vulnerabilities. Results are shown in the job log and do not fail the build.

The build starts each main tool once and fails if one is missing or broken, so a bad weekly update is not
published. The GitHub Actions are pinned to commit SHAs.

[Dependabot](.github/dependabot.yml) checks the GitHub Actions weekly and opens a PR when a new version is out.

## Customizing

- **Add apt packages:** append them to the big `apt-get install` list in the `Dockerfile`.
- **Add Python tools:** prefer the `python3-*` apt package; otherwise add a `pipx install <tool>` line for CLI tools.
- **Change the wallpaper:** replace `wallpaper.jpg`.
- **Bump Kasm version:** change the `FROM` tag (e.g. `kasmweb/kali-rolling-desktop:<version>-rolling-weekly`).

## Disclaimer

This image is intended for authorized security testing, CTFs and learning only. Only use these tools on
systems you own or have explicit permission to test.

## License

The Dockerfile, workflow and documentation in this repository are released under the [MIT License](LICENSE).

**`wallpaper.jpg` is excluded from the MIT License.** It features the Kali Linux name and dragon logo, which
belong to their respective owners, and no rights to it are granted here. If you reuse this project, check that
you may use the image or replace it with your own.

The software installed in the image keeps its own licenses. This project is not affiliated with or endorsed by
Kali Linux, OffSec or Kasm Technologies.
