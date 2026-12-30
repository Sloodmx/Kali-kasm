FROM kasmweb/kali-rolling-desktop:1.19.0-rolling-weekly

USER root

ENV DEBIAN_FRONTEND=noninteractive \
    PIPX_HOME=/opt/pipx \
    PIPX_BIN_DIR=/usr/local/bin

# System tools, pentest tools and Python packages from the Kali repos
RUN apt-get update && apt-get install -y --no-install-recommends \
    iputils-ping \
    iproute2 \
    net-tools \
    dnsutils \
    curl \
    wget \
    unzip \
    nmap \
    tmux \
    fzf \
    zsh \
    gawk \
    python3-pip \
    python3-dev \
    python3-unicorn \
    python3-impacket \
    python3-scapy \
    python3-xmltodict \
    python3-pwntools \
    pipx \
    build-essential \
    cmake \
    pkg-config \
    libffi-dev \
    git \
    vim \
    nano \
    netcat-openbsd \
    wordlists \
    gobuster \
    hashcat \
    pocl-opencl-icd \
    wfuzz \
    recon-ng \
    whois \
    traceroute \
    exploitdb \
    ffuf \
    amass \
    evil-winrm \
    netexec \
    sqlmap \
    dirsearch \
    nuclei \
    socat \
    tcpdump \
    jq \
    htop \
    xclip \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Kali gives nmap a capability (NET_ADMIN) that Docker does not grant by default, so it cannot
# even start. NET_RAW is enough for SYN scans without sudo.
RUN setcap cap_net_raw,cap_net_bind_service+eip /usr/lib/nmap/nmap

# Python CLI tools in isolated environments (does not touch apt-managed Python packages)
RUN pipx install bbot \
    && rm -rf /root/.cache/pip

# SecLists
RUN git clone --depth 1 https://github.com/danielmiessler/SecLists /usr/share/seclists \
    && rm -rf /usr/share/seclists/.git

# Shell, editor and desktop configuration
RUN git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git /home/kasm-default-profile/.oh-my-zsh \
    && git clone --depth 1 https://github.com/zsh-users/zsh-autosuggestions \
       /home/kasm-default-profile/.oh-my-zsh/custom/plugins/zsh-autosuggestions \
    && cp /home/kasm-default-profile/.oh-my-zsh/templates/zshrc.zsh-template /home/kasm-default-profile/.zshrc \
    && sed -i 's/ZSH_THEME="robbyrussell"/ZSH_THEME=""/' /home/kasm-default-profile/.zshrc \
    && sed -i 's/plugins=(git)/plugins=(git zsh-autosuggestions)/' /home/kasm-default-profile/.zshrc \
    && sed -i '1i ZSH_DISABLE_COMPFIX="true"' /home/kasm-default-profile/.zshrc \
    && printf 'set number\nsyntax on\nset tabstop=4\nset autoindent\nset mouse=a\n' \
       > /home/kasm-default-profile/.vimrc \
    # Remove the "Root Terminal Emulator" launcher from the XFCE panel (matched by content, not by file ID)
    && grep -rlE '^Name=Root Terminal' /home/kasm-default-profile/.config/xfce4/panel/ 2>/dev/null \
       | xargs -r rm -f \
    # Fix Zsh permissions
    && chown -R root:root /usr/share/zsh /usr/local/share/zsh \
    && chmod -R 755 /usr/share/zsh /usr/local/share/zsh \
    && chmod -R go-w /usr/share/zsh /usr/local/share/zsh \
    # Force Zsh for interactive terminals
    && echo '[ -t 1 ] && [ -z "$ZSH_VERSION" ] && exec /usr/bin/zsh -l' >> /etc/bash.bashrc

# Zsh configuration
RUN cat >> /home/kasm-default-profile/.zshrc << 'EOF'
alias ll="ls -la"
alias ports="ss -tulpn"
alias myip="curl -s ifconfig.me"
alias cls=clear
alias grep="grep --color=auto"
export HISTSIZE=10000
export HISTFILE=~/.zsh_history
export SAVEHIST=10000
setopt HIST_IGNORE_DUPS
PROMPT='%F{blue}┌──(%F{red}%n㉿%m%F{blue})-[%F{white}%~%F{blue}]
└─%F{red}%#%f '
EOF

# Wallpaper
COPY wallpaper.jpg /home/kasm-default-profile/Downloads/wallpaper.jpg

# Fail the build if a tool is missing or cannot start, so a broken image is never published
RUN set -e; export HOME=/tmp/smoke; mkdir -p "$HOME"; \
    for cmd in "nmap --version" "amass -version" "recon-ng --version" "nuclei -version" "bbot --version" \
               "gobuster --version" "ffuf -V" "wfuzz --help" "dirsearch --version" "sqlmap --version" \
               "netexec --version" "evil-winrm --version" "hashcat --version" "searchsploit --help" \
               "tmux -V" "socat -V" "tcpdump --version" "jq --version" "zsh --version" "whois --version"; do \
        command -v "${cmd%% *}" > /dev/null || { echo "MISSING: $cmd"; exit 1; }; \
        out=$(timeout 120 $cmd < /dev/null 2>&1 || true); \
        echo "== $cmd: $(echo "$out" | grep -m1 . || true)"; \
        if echo "$out" | grep -qE 'Traceback|ModuleNotFoundError|LoadError|error while loading shared|Operation not permitted'; then \
            echo "$out"; echo "BROKEN: $cmd"; exit 1; \
        fi; \
    done; \
    setpriv --reuid=1000 --regid=1000 --clear-groups nmap -sS -p 1 127.0.0.1; \
    python3 -c "import impacket, scapy, unicorn, xmltodict, pwnlib"; \
    test -e /usr/share/wordlists/rockyou.txt.gz -o -e /usr/share/wordlists/rockyou.txt; \
    test -d /usr/share/seclists/Discovery; \
    echo "Panel launchers:"; grep -rh '^Name=' /home/kasm-default-profile/.config/xfce4/panel/ || true; \
    rm -rf /tmp/smoke
