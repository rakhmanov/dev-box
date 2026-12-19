# Ubuntu 24.04 / 26.04 Dev Environment (WSL2 and Desktop)

This repo bootstraps a development environment with `just`, `fish`, and `mise`.
Tool installs are pinned to major/minor version lines in `Justfile` for repeatable bootstraps.

It detects where it runs and sets fish up accordingly:

| Environment | How fish is started | Where `~/.path_additions` (mise shims, krew) is sourced |
|---|---|---|
| WSL | `exec fish` at the end of `~/.bashrc` | `~/.profile` |
| Desktop (GNOME) | new **Fish (dev-box)** terminal profile; login shell stays bash | `~/.bashrc` (interactive bash only) |
| Headless (server/SSH) | `chsh` to fish | `~/.profile` |

On a desktop, `~/.profile` is left alone because the graphical login reads it: system apps keep using Ubuntu's own `python3`, `node`, etc.
Interactive bash (terminals, editors, AI coding agents) still gets the mise tools through `~/.bashrc`.
Override detection with `DEVBOX_ENV=wsl|desktop|headless`.

## What Gets Installed

- Core packages: `build-essential`, `git`, `curl`, `wget`, `unzip`, `fzf`, `yq`, `jq`, `ripgrep`, `fd-find`
- Shell/runtime manager: `fish`, `mise`
- Languages/tools: `go`, `python`, `nodejs`, `terraform`, `terragrunt`, `kubectl`, `awscli`, `task`, `helm`, `kustomize`, `starship`
- Kubernetes extras: `krew`, `kubectl-ns`, `kubectl-ctx`, `node-shell`

## Quick Start (Inside an Existing Ubuntu WSL)

1. Install `just`.
```bash
sudo apt update
sudo apt install -y just
```

2. Run bootstrap from this repo.
```bash
just bootstrap "Full Name" "email@example.com"
```

3. Optional: install only managed tools.
```bash
just install_tools
```

4. Optional: run full OS package upgrade.
```bash
just apt_full_upgrade
```

## Quick Start (Ubuntu Desktop)

Same commands as above, run from a normal terminal:
```bash
sudo apt update && sudo apt install -y just
just bootstrap "Full Name" "email@example.com"
```

Then open a fish tab from the terminal's new-tab menu (the arrow next to `+`) and pick **Fish (dev-box)**.
Your default profile and login shell are not changed.

- Make fish the default profile: `DEVBOX_DEFAULT_PROFILE=1 just terminal_profile`
- Leaving out the name/email keeps your existing git identity.
- VS Code extensions: `just vscode_extensions` (works without a Remote session on desktop).

To undo: delete the profile in the terminal's Preferences, and remove `~/.config/fish` and `~/.config/mise` if you want the tools gone.

## Desktop Extras (Moving from Windows)

Optional, run after `just bootstrap` on Ubuntu Desktop. Tested on Ubuntu 26.04 / GNOME 50 on an HP ZBook 8 G1a (Ryzen AI 9 HX PRO 375, Radeon 890M, XDNA 2 NPU).

```bash
just desktop
```

That runs each of these, which also work on their own:

| Recipe | What it does |
|---|---|
| `just desktop_apps` | Chrome, VS Code (snap), VLC, codecs, Flatpak + Flathub, GNOME Camera, GNOME Tweaks, Extension Manager; lists firmware updates |
| `just desktop_tweaks` | Turns off Automatic Screen Brightness (light sensor), which makes brightness jumpy |
| `just windows_layout` | ArcMenu (Start menu: all apps + pinned side by side, Windows 10 layout) + Dash to Panel (taskbar); disables Ubuntu Dock |
| `just docker` | Docker, Compose, Buildx from Ubuntu packages; adds you to `docker`, `render`, `video` |
| `just gpu_check` | Runs `rocminfo` in a container to confirm it sees the AMD GPU |

Notes:
- `windows_layout` installs from extensions.gnome.org through GNOME Shell: click **Install** in the dialog it shows. No re-login needed. Pins Chrome, VS Code, Files, Terminal, Firefox and Settings (only those installed, and only while the pins are still ArcMenu's defaults, which point at app ids missing on 26.04). `ARCMENU_LAYOUT=11 just windows_layout` gives the Windows 11 menu, which hides the app list behind an "All apps" button. Undo: disable both in Extension Manager, re-enable Ubuntu Dock.
- Log out and back in after `just docker` so the groups apply (docker without `sudo`). The `docker` group is root-equivalent.
- Brightness still too coarse? `Shift` + brightness keys moves in small steps.
- Touchpad scrolling is left on Ubuntu's default (natural), which already matches the Windows touchpad default. Don't "fix" it.
- Firmware: `fwupdmgr update` applies BIOS/firmware updates listed by `desktop_apps`; no vendor Windows tool needed.

### AMD GPU in Containers

The in-kernel `amdgpu` driver is enough; no ROCm install on the host. Pass the devices and the host's group **IDs** (by name fails: the image has no `render` group, giving `Unable to find group render`):

```bash
docker run --device /dev/kfd --device /dev/dri \
  --group-add $(getent group video | cut -d: -f3) \
  --group-add $(getent group render | cut -d: -f3) \
  --security-opt seccomp=unconfined <image>
```

Compose (replace the IDs with yours from `getent group video render`):
```yaml
    devices: ["/dev/kfd", "/dev/dri"]
    group_add: ["44", "990"]
    security_opt: ["seccomp=unconfined"]
```

- `/dev/kfd` is ROCm compute (PyTorch ROCm, Ollama `:rocm`, llama.cpp ROCm); `/dev/dri` alone is enough for Vulkan, OpenGL and video encode/decode.
- The 890M is gfx1150. If an image says the GPU is unsupported, add `-e HSA_OVERRIDE_GFX_VERSION=11.0.0`.
- For LLMs on these iGPUs, Vulkan builds (llama.cpp Vulkan) are often as fast and more reliable than ROCm.
- The iGPU uses system RAM; raise the BIOS "UMA frame buffer" size for bigger models.

### AMD NPU (Ryzen AI, XDNA 2)

Not automated yet; state as of Dec 2026:
- The kernel side already works on Ubuntu 26.04: `amdxdna` driver, `/dev/accel/accel0` (group `render`), firmware in `/lib/firmware/amdnpu`.
- Userspace: `sudo apt install libxrt-npu2 libxrt-utils-npu` (XRT runtime, `xrt-smi`).
- LLMs and Whisper on the NPU: [FastFlowLM](https://fastflowlm.com/docs/install_lin/), optionally behind [Lemonade](https://lemonade-server.ai/flm_npu_linux.html) (OpenAI-compatible server). XDNA 2 only (Ryzen AI 300+); XDNA 1 (7040/8040) is not supported on Linux.
- PyTorch cannot target the NPU directly. Export to ONNX and run with ONNX Runtime + Vitis AI EP from [Ryzen AI Software](https://ryzenai.docs.amd.com/) (inference only). Train and develop on the GPU with ROCm instead.
- Expect lower power but usually lower speed than the 890M for LLMs.

## WSL Provisioning (Windows Host)
Use this section only if you want to create a fresh distro/profile.

### 1. Choose a Base Tar

Option A: Download Ubuntu 24.04 cloud image.

Run in `Windows PowerShell`:
```powershell
wsl --shutdown
```

Run in `Ubuntu/WSL shell` or any Linux shell:
```bash
wget https://cloud-images.ubuntu.com/releases/noble/release/ubuntu-24.04-server-cloudimg-amd64-root.tar.xz -O ubuntu-24.04.tar.xz
```

Option B: Export an existing distro.

Run in `Windows PowerShell`:
```powershell
wsl --export Ubuntu-24.04 existing-ubuntu-24.04.tar
```

### 2. Import as a New Distro

Run in `Windows PowerShell`:
```powershell
wsl --import dev-box C:\WSL\dev-box ubuntu-24.04.tar.xz
```

### 3. First Boot and User Setup

Run in `Windows PowerShell`:
```powershell
wsl -d dev-box -u root
```

Then run inside that Linux shell:
```bash
USERNAME=admin
PASSWORD=password

useradd -m -s /bin/bash -g admin "$USERNAME"
echo "$USERNAME:$PASSWORD" | chpasswd
usermod -aG sudo "$USERNAME"

printf "[user]\ndefault=%s\n" "$USERNAME" > /etc/wsl.conf
exit
```

### 4. Re-open as the New User

Run in `Windows PowerShell`:
```powershell
wsl --terminate dev-box
wsl -d dev-box
```

Optional: set as default distro.
```powershell
wsl --set-default dev-box
```

### 5. Bootstrap This Repo

```powershell
wsl -d dev-box
```

Inside `dev-box`:

```bash
cd /mnt/c/Projects/dev-os
sudo apt update && sudo apt install -y just
just bootstrap "Full Name" "email@example.com"
```

---
Issue with interop and Rancher Desktop
```
sudo sh -c 'echo :WSLInterop:M::MZ::/init:PF > /usr/lib/binfmt.d/WSLInterop.conf'
sudo sh -c 'cat /usr/lib/binfmt.d/WSLInterop.conf > /proc/sys/fs/binfmt_misc/register'
```
