#!/usr/bin/env bash
set -e

source "$(dirname "$0")/../_bootstrap.sh"

# WSL: extensions must be installed from a VS Code Remote session.
# Desktop: VS Code runs natively, so `code` works directly.
if [ -n "${VSCODE_IPC_HOOK_CLI:-}" ] || { [ "$DEVBOX_ENV" = desktop ] && command -v code >/dev/null 2>&1; }; then
    code --install-extension ms-azuretools.vscode-docker
    code --install-extension golang.go
    code --install-extension ms-python.python
    code --install-extension ms-python.vscode-pylance
    code --install-extension hashicorp.terraform
    code --install-extension ms-kubernetes-tools.vscode-kubernetes-tools
    code --install-extension amazonwebservices.aws-toolkit-vscode
    code --install-extension redhat.vscode-yaml
else
  echo "Skipping VS Code extension install: not in a VS Code Remote session and no desktop 'code' found."
fi
