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
    && install -d -o vscode -g vscode /workspaces/profiles \
    && rm /etc/apt/apt.conf.d/docker-clean \
    && echo 'Binary::apt::APT::Keep-Downloaded-Packages "true";' >/etc/apt/apt.conf.d/keep-cache
COPY --chmod=0644 .devcontainer/managed-settings.json /etc/claude-code/managed-settings.json

ENV CLAUDE_CONFIG_DIR=/home/vscode/.claude \
    NODE_OPTIONS=--dns-result-order=ipv4first \
    HISTFILE=/home/vscode/.local/state/shell-history/.zsh_history \
    PATH=/home/vscode/.local/share/mise/shims:$PATH

USER vscode
# A new named volume takes its owner from the mount point, so each one exists here.
RUN mkdir -p ~/.claude/projects ~/.local/state/shell-history ~/.cache/mise \
        ~/.vscode-server/extensions ~/.config/mise \
    && echo 'eval "$(mise activate zsh)"' >> ~/.zshrc
# Base tools first, in their own layer: editing an optional environment keeps them cached.
# The cache mount keeps downloads between builds and stays out of the image; at run time
# ~/.cache/mise is the mise-cache volume.
COPY --chown=vscode:vscode --chmod=0644 .devcontainer/mise/config.toml /home/vscode/.config/mise/config.toml
RUN --mount=type=cache,target=/home/vscode/.cache/mise,uid=1000,gid=1000 \
    MISE_ENV=container mise install
# Every optional config.<env>.toml; only the chosen environments install. Their system packages
# (apt, through sudo) and Python packages (uv) are cached too; apt keeps its downloads because
# docker-clean is gone above.
COPY --chown=vscode:vscode --chmod=a+rX .devcontainer/mise/ /home/vscode/.config/mise/
ARG WS_CONTAINER_MISE_ENV
RUN --mount=type=cache,target=/home/vscode/.cache/mise,uid=1000,gid=1000 \
    --mount=type=cache,target=/home/vscode/.cache/uv,uid=1000,gid=1000 \
    --mount=type=cache,target=/var/cache/apt,sharing=locked \
    --mount=type=cache,target=/var/lib/apt,sharing=locked \
    [ -z "$WS_CONTAINER_MISE_ENV" ] || MISE_ENV="container,$WS_CONTAINER_MISE_ENV" mise install
# Global tasks, after the tools so that editing a task keeps that layer. lib/ stays
# non-executable, or mise would list it as a task.
COPY --chown=vscode:vscode --chmod=0755 .devcontainer/container-tasks/org /home/vscode/.config/mise/tasks/org
COPY --chown=vscode:vscode --chmod=a+rX .devcontainer/container-tasks/lib /home/vscode/.config/mise/tasks/lib
