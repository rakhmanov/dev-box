set shell := ["bash", "-cu"]

go_version := "1.26"
nodejs_version := "24"
python_version := "3.12"
terraform_version := "1"
kubectl_version := "latest"
awscli_version := "latest"
terragrunt_version := "latest"
starship_version := "1"
task_version := "3"
helm_version := "latest"
kustomize_version := "latest"

default:
    just bootstrap

bootstrap name="" email="":
    just apt_prepare
    just set_git_config "{{name}}" "{{email}}"
    ./scripts/fish_setup.sh
    ./scripts/mise_setup.sh
    just install_tools
    ./scripts/starship_setup.sh
    ./scripts/fish_completions_setup.sh
    ./scripts/krew_setup.sh
    ./scripts/terminal_profile_setup.sh
    echo "Completed"

# libncurses-dev replaces libncurses5-dev/libncursesw5-dev (gone in 26.04, present in 24.04)
apt_prepare:
    sudo apt update
    sudo apt install -y git curl wget unzip build-essential \
    fish fzf yq jq ripgrep fd-find \
    libssl-dev zlib1g-dev libbz2-dev libreadline-dev \
    libsqlite3-dev llvm libncurses-dev \
    xz-utils tk-dev libffi-dev liblzma-dev

apt_full_upgrade:
    sudo apt update && sudo apt upgrade -y

# Empty values leave the existing git identity alone
set_git_config name email:
    if [ -n "{{name}}" ]; then git config --global user.name "{{name}}"; fi
    if [ -n "{{email}}" ]; then git config --global user.email "{{email}}"; fi

# Add the "Fish (dev-box)" terminal profile (desktop only)
terminal_profile:
    ./scripts/terminal_profile_setup.sh

install_tools:
    just install_and_set go {{go_version}}
    just install_and_set usage latest
    just install_and_set nodejs {{nodejs_version}}
    just install_and_set python {{python_version}}
    just install_and_set terraform {{terraform_version}}
    just install_and_set kubectl {{kubectl_version}}
    just install_and_set awscli {{awscli_version}}
    just install_and_set terragrunt {{terragrunt_version}}
    just install_and_set starship {{starship_version}}
    just install_and_set task {{task_version}}
    just install_and_set helm {{helm_version}}
    just install_and_set kustomize {{kustomize_version}}

# WSL: run from a VS Code Remote terminal. Desktop: run anywhere.
vscode_extensions:
    ./scripts/vscode_extensions_setup.sh

# Ubuntu Desktop extras for a Windows migrant (desktop-only steps skip themselves elsewhere)
desktop:
    just desktop_apps
    just desktop_tweaks
    just windows_layout
    just docker

# Chrome, VS Code, VLC, codecs, Flatpak + Flathub, GNOME Camera, Tweaks, Extension Manager
desktop_apps:
    ./scripts/desktop_apps_setup.sh

# Stop jumpy auto-brightness (ambient light sensor)
desktop_tweaks:
    ./scripts/desktop_tweaks_setup.sh

# ArcMenu Start menu + Dash to Panel taskbar (replaces Ubuntu Dock)
windows_layout:
    ./scripts/windows_layout_setup.sh

# Docker, Compose, Buildx + docker/render/video groups for GPU/NPU passthrough
docker:
    ./scripts/docker_setup.sh

# Prove a container can see the AMD GPU via ROCm
gpu_check:
    ./scripts/gpu_check.sh

# Internal functions
@install_and_set app version:
    ~/.local/bin/mise use --global {{app}}@{{version}}
