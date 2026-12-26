#!/usr/bin/env bash
set -euo pipefail

export DBX_CONTAINER_MANAGER=podman
if ! podman container exists pengvin; then
  # 上游通过容器名和标记文件判断是否可用 pacman 安装编译依赖。
  distrobox create --yes --name pengvin --image docker.io/library/archlinux:latest \
    --init-hooks 'touch /etc/pengvin-installer-box'
fi

# 保留终端供 rad auth 交互使用。
distrobox enter -n pengvin -- /bin/bash -euo pipefail -c '
  if [[ ! -f /etc/pengvin-installer-box ]]; then
    echo "已有同名容器缺少 PengVIn 标记，停止安装。" >&2
    exit 1
  fi
  sudo pacman -Syu --needed --noconfirm git curl openssh xz vulkan-radeon
  export PATH="$HOME/.radicle/bin:/usr/local/bin:/usr/bin"
  if ! command -v rad >/dev/null; then
    curl -fsSL https://radicle.dev/install | sh
  fi
  rad auth
  rad node start

  work=$(mktemp -d)
  cd "$work"
  seed=z6MkoD4tKh4U8QKLQi5c91QMrAPJNVKsXEmfXEWHnZN5YenP
  rad node connect --timeout 4s "$seed@hkm0b4ywrts.sn.mynetname.net:8776" || true
  rad clone --seed "$seed" --scope followed --timeout 90s \
    --signed-refs-feature-level parent rad:z2K8fticzSEZb5PF9YDFk2GHY3V3b PengVIn
  bash PengVIn/install.sh
'
