#!/usr/bin/env bash
# systemd-oomd 杀掉 cgroup 后，通过 KDE 桌面通知告知当前用户。
# 调用方（Home Manager 用户服务）通过 runtimeInputs 提供 gdbus 与 notify-send，
# 因此这里不依赖 PATH 里的工具，也不写死 /nix/store 绝对路径。
set -u

# 把 systemd-oomd 的 reason 翻译成中文，未知值原样显示（man org.freedesktop.oom1(5)）。
reason_text() {
  case "$1" in
    memory-pressure|"") echo "内存压力过高" ;;
    memory-used) echo "内存和 swap 用量过高" ;;
    *) echo "$1" ;;
  esac
}

# 从 cgroup 路径取 unit 名称：basename，并按文件名去掉 .scope/.service 后缀。
cgroup_unit() {
  local base="${1##*/}"
  if [[ "$base" == *.* ]]; then
    base="${base%.*}"
  fi
  echo "$base"
}

# 用 notify-send 弹出通知。任何失败都被吞掉，避免监听服务退出。
notify_user() {
  local cgroup="$1" reason="$2" unit reason_zh
  unit="$(cgroup_unit "$cgroup")"
  reason_zh="$(reason_text "$reason")"
  notify-send --app-name=systemd-oomd --urgency=critical --icon=process-stop \
    "systemd-oomd 终止了一个进程" \
    "cgroup：${unit}（${cgroup}）"$'\n'"原因：${reason_zh}" >/dev/null 2>&1 || true
}

# 解析一条 gdbus monitor 输出行，只处理 org.freedesktop.oom1.Manager.Killed。
# 匹配成功把 cgroup/reason 写入调用方同名全局变量并返回 0，否则返回 1。
# 信号格式形如：
#   /org/freedesktop/oom1: org.freedesktop.oom1.Manager.Killed ('/user.slice/...', 'memory-pressure')
# 启动时的 "Monitoring signals..." / "The name ... is owned by ..." 等行会被忽略。
parsed_cgroup=
parsed_reason=
parse_killed() {
  local line="$1" rest
  parsed_cgroup=
  parsed_reason=
  [[ "$line" == *"org.freedesktop.oom1.Manager.Killed"* ]] || return 1
  rest="${line#*Manager.Killed}"
  [[ "$rest" =~ \'([^\']*)\'.*\'([^\']*)\' ]] || return 1
  parsed_cgroup="${BASH_REMATCH[1]}"
  parsed_reason="${BASH_REMATCH[2]}"
}

# 持续读取 gdbus monitor 输出并逐行处理。
listen() {
  local line
  gdbus monitor --system --dest org.freedesktop.oom1 --object-path /org/freedesktop/oom1 |
    while IFS= read -r line; do
      if parse_killed "$line"; then
        notify_user "$parsed_cgroup" "$parsed_reason"
      fi
    done
}

# 允许测试直接 source 本文件里的函数，而无需启动监听循环。
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  listen
fi
