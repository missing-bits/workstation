# syntax=docker/dockerfile:1.14
# Passwordless sudo from the base image stays: accepted for a local development container,
# where installing a missing system package matters more than confining vscode.
FROM mcr.microsoft.com/devcontainers/base:2.2.7-trixie

# mise from its install script, unpinned unless MISE_VERSION is given: the developer's choice
# over a checksummed release. Empty and "latest" are unset, as the script takes the value literally.
ARG MISE_VERSION
ADD --chmod=0644 https://mise.run /tmp/mise-install.sh
RUN case "${MISE_VERSION-}" in ''|latest) unset MISE_VERSION ;; esac \
    && MISE_INSTALL_PATH=/usr/local/bin/mise sh /tmp/mise-install.sh \
    && rm /tmp/mise-install.sh \
    && chsh -s /usr/bin/zsh vscode \
    && install -d /etc/claude-code \
    && install -d -o vscode -g vscode /workspaces/profiles
COPY --chmod=0644 .devcontainer/managed-settings.json /etc/claude-code/managed-settings.json

# Base tools in the image, in mise's system directory: ~/.local/share/mise is a volume for the tools
# of the optional environments, which install in the container. At run time /etc/mise is the
# mounted .devcontainer/mise/, so editing an environment needs no image build.
COPY --chmod=0644 .devcontainer/mise/config.toml /etc/mise/config.toml
RUN --mount=type=cache,target=/root/.cache/mise \
    MISE_ENV=container mise install --system

ENV CLAUDE_CONFIG_DIR=/home/vscode/.claude \
    NODE_OPTIONS=--dns-result-order=ipv4first \
    HISTFILE=/home/vscode/.local/state/shell-history/.zsh_history \
    PATH=/home/vscode/.local/share/mise/shims:/usr/local/share/mise/shims:$PATH

USER vscode
# A new named volume takes its owner from the mount point, so each one exists here; a subpath
# mount gets no copy, but its parents would otherwise be created by root.
RUN mkdir -p ~/.claude/projects ~/.local/state/shell-history ~/.cache/mise ~/.cache/ms-playwright \
        ~/.local/share/mise ~/.vscode-server/extensions ~/.config/mise \
    && echo 'eval "$(mise activate zsh)"' >> ~/.zshrc
# Global tasks, after the tools so that editing a task keeps that layer. lib/ stays
# non-executable, or mise would list it as a task.
COPY --chown=vscode:vscode --chmod=0755 .devcontainer/container-tasks/org /home/vscode/.config/mise/tasks/org
COPY --chown=vscode:vscode --chmod=a+rX .devcontainer/container-tasks/lib /home/vscode/.config/mise/tasks/lib
