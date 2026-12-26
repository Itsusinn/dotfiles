#!/usr/bin/env bash
# 仅迁移本机的单一 age 接收者。保留旧私钥供系统回滚。
set -euo pipefail
umask 077
key=/var/lib/sops-nix/key.txt
old=$(awk '$1 == "recipient:" {print $2}' secrets.yaml)
if [[ ! $old =~ ^age1[a-z0-9]{58}$ ]] || ! grep -Fxq "      $old" .sops.yaml; then
  echo '需要唯一且与 .sops.yaml 匹配的传统 age 接收者，可能已经迁移。' >&2
  exit 1
fi
git diff --quiet HEAD -- .sops.yaml secrets.yaml || {
  echo '请先保存并提交现有的 SOPS 文件改动。' >&2
  exit 1
}

# 私钥只在 root 目录中读写。中断后重试时复用已生成的混合密钥。
sudo SOPS_AGE_KEY_FILE="$key" sops decrypt secrets.yaml >/dev/null
new=$(sudo sh -eu -c '
  umask 077
  key=$1
  if ! age-keygen -y "$key" | grep -q "^age1pq1"; then
    tmp=$(mktemp "$key.XXXXXXXX")
    trap '\''rm -f -- "$tmp"'\'' EXIT
    cat "$key" > "$tmp"
    printf "\n" >> "$tmp"
    age-keygen -pq >> "$tmp" 2>/dev/null
    age-keygen -y "$tmp" | grep -q "^age1pq1"
    mv -f "$tmp" "$key"
  fi
  age-keygen -y "$key" | grep "^age1pq1"
' sh "$key")
[[ $new =~ ^age1pq1[a-z0-9]+$ ]]

# rotate 同时更换数据密钥，避免历史文件中的旧数据密钥解开新密文。
tmp=$(mktemp -d .sops-pq.XXXXXXXX)
trap 'rm -f -- "$tmp/secrets.yaml" "$tmp/.sops.yaml"; rmdir "$tmp"' EXIT
sudo SOPS_AGE_KEY_FILE="$key" sops rotate --rm-age "$old" --add-age "$new" secrets.yaml > "$tmp/secrets.yaml"
[[ $(awk '$1 == "recipient:" {print $2}' "$tmp/secrets.yaml") == "$new" ]]
sudo SOPS_AGE_KEY_FILE="$key" sops decrypt "$tmp/secrets.yaml" >/dev/null
sed "s/$old/$new/" .sops.yaml > "$tmp/.sops.yaml"
mv "$tmp/secrets.yaml" secrets.yaml
mv "$tmp/.sops.yaml" .sops.yaml
echo '迁移完成。请重新离线备份 /var/lib/sops-nix/key.txt，并一起提交 .sops.yaml 和 secrets.yaml。'
