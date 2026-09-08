# Ubuntu 24.04 Dev Environment (WSL2-Friendly)

This repo bootstraps a development environment with `just`, `fish`, and `mise`.
Tool installs are pinned to major/minor version lines in `Justfile` for repeatable bootstraps.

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

Run in `Windows PowerShell`, using the tar you produced in step 1.

Option A (cloud image):
```powershell
wsl --import dev-box C:\WSL\dev-box ubuntu-24.04.tar.xz
```

Option B (exported distro):
```powershell
wsl --import dev-box C:\WSL\dev-box existing-ubuntu-24.04.tar
```

### 3. First Boot and User Setup

Run in `Windows PowerShell`:
```powershell
wsl -d dev-box -u root
```

An exported distro (Option B) already carries your user account. Check before creating one:
```bash
id <username>
```

If it exists and lists `sudo` among its groups, skip ahead to the `wsl.conf` step. Otherwise create it:
```bash
USERNAME=admin
PASSWORD=password

useradd -m -s /bin/bash "$USERNAME"
echo "$USERNAME:$PASSWORD" | chpasswd
usermod -aG sudo "$USERNAME"
```

Do not pass `-g admin` to `useradd`. That sets `admin` as the primary group, which grants nothing; sudo access comes from membership in the `sudo` group.

Then set the default user. Write both sections — the cloud image and most exports already contain `[boot] systemd=true`, and redirecting over `/etc/wsl.conf` with `>` silently drops it:
```bash
printf '[boot]\nsystemd=true\n\n[user]\ndefault=%s\n' "$USERNAME" > /etc/wsl.conf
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
sudo apt update && sudo apt install -y just git
git clone https://github.com/rakhmanov/dev-box.git ~/dev-box
cd ~/dev-box
just bootstrap "Full Name" "email@example.com"
```

## Disk Maintenance

A WSL2 `ext4.vhdx` grows as you use it and never shrinks on its own. To reclaim space:

1. Release freed blocks from inside the distro. This step is what actually makes the space reclaimable:
```bash
sudo fstrim -av
```

2. Shut WSL down. Run in `Windows PowerShell`:
```powershell
wsl --shutdown
```

3. Compact the disk with `diskpart`:
```
diskpart
select vdisk file="C:\WSL\dev-box\ext4.vhdx"
attach vdisk readonly
compact vdisk
detach vdisk
exit
```

`Optimize-VHD -Path C:\WSL\dev-box\ext4.vhdx -Mode Full` does the same job, but it ships with the Hyper-V PowerShell module rather than Windows itself. If the cmdlet is not recognized, install it first:
```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-Management-PowerShell
```

### Disk commands to avoid

**Never run `fsutil sparse setrange` against an `ext4.vhdx`.** It is not a compaction command. It punches a hole in the given byte range — deallocating those clusters and making them read back as zeros. Applied across the whole file it destroys the entire virtual disk in one shot, and on a TRIM-enabled SSD the data is not recoverable by any tool. The symptom afterwards is:
```
Failed to attach disk '\\?\C:\WSL\<distro>\ext4.vhdx' to WSL2: The file or directory is corrupted and unreadable.
Error code: Wsl/Service/CreateInstance/MountDisk/HCS/0x80070570
```

`wsl --manage <distro> --set-sparse true` is rejected on current WSL builds with "Sparse VHD support is currently disabled due to potential data corruption". Do not force it with `--allow-unsafe`; use the `diskpart` route above instead.

`wsl --compact` is not a real argument and never has been. Toggling the sparse flag with `fsutil sparse setflag` does not compact anything either — clearing it re-inflates the file to its full logical size.

---
Issue with interop and Rancher Desktop
```
sudo sh -c 'echo :WSLInterop:M::MZ::/init:PF > /usr/lib/binfmt.d/WSLInterop.conf'
sudo sh -c 'cat /usr/lib/binfmt.d/WSLInterop.conf > /proc/sys/fs/binfmt_misc/register'
```
