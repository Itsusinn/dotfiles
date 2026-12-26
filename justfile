set default-list

# 立即切换并设为启动默认。提供提交信息时，成功后提交已暂存的变更。
switch message="": (_deploy "switch" message)

# 仅设为下次启动的默认配置。提供提交信息时，成功后提交已暂存的变更。
boot message="": (_deploy "boot" message)

alias reboot := boot

# 只构建系统，不切换，也不生成 result 链接。
build:
  nix build .#nixosConfigurations.nixos.config.system.build.toplevel --no-link

# 临时激活配置，保留下次启动的默认配置。
test:
  sudo nixos-rebuild test --flake .#nixos

[positional-arguments]
_deploy action message:
  #!/usr/bin/env bash
  set -euo pipefail
  action="$1"
  message="$2"
  if [[ -n "$message" ]]; then
    # 构建耗时可能很长，避免把期间新暂存的变更一起提交。
    staged=$(git write-tree)
    if ! git diff --quiet; then
      echo '注意：构建会包含已跟踪文件的未暂存修改，提交只包含暂存区。' >&2
    fi
  fi

  sudo nixos-rebuild "$action" --flake .#nixos

  if [[ -n "$message" ]]; then
    if [[ "$(git write-tree)" != "$staged" ]]; then
      echo '部署成功，但暂存区已变化。请检查后手动提交。' >&2
      exit 1
    fi
    if git diff --cached --quiet; then
      echo '部署成功，暂存区没有变更，跳过提交。'
    else
      git commit -m "$message"
    fi
  fi

update:
  nix flake update

# 只清理超过 7 天的非当前系统代，保留用户 profile 和 Store 对象。
clean:
  sudo nix profile wipe-history --profile /nix/var/nix/profiles/system --older-than 7d

# 只回收失去引用的 Store 对象，保留所有 profile 历史。
gc:
  sudo nix store gc

# sudo age-keygen -o /var/lib/sops-nix/key.txt
sops:
  sudo EDITOR=nvim SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt sops secrets.yaml

# 将现有 age 密文迁移到 ML-KEM-768 + X25519，保留旧私钥用于回滚。
sops-pq:
  bash scripts/sops-pq.sh

# 使用当前用户的 Podman 创建 PengVIn 容器并运行上游安装程序。
pengvin:
  bash scripts/pengvin.sh
