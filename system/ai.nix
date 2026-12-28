{
  config,
  lib,
  pkgs-unstable,
  ...
}:

let
  # 使用 nixpkgs-unstable 的 llama-cpp-rocm，及时跟进新版架构与特性而不影响主系统基线。
  llamaCpp = pkgs-unstable.llama-cpp-rocm;
in
{
  # 本地离线推理与翻译服务（llama.cpp + ROCm，面向 RX 7900 XTX 24G 独显）。
  # 本机无 impermanence，/ 与 /var 位于同一块 915 GiB 持久化 ext4 分区，
  # 模型缓存落在 StateDirectory 下的 /var/lib/llama-cpp/cache。
  # llama-server 默认开启 --cors-origins '*'（未启用内置工具或 MCP 代理时），
  # 放行 Firefox 翻译扩展与本地回环跨域请求，并随 -hf 默认拉取配套 mmproj。
  environment.systemPackages = [
    llamaCpp
  ];

  services.llama-cpp = {
    enable = true;
    package = llamaCpp;
    settings = {
      host = "127.0.0.1";
      port = 8080;
      # 首次启动自动从 HuggingFace 拉取 UD-IQ4_XS 分片及默认配套 mmproj（视觉看图），
      # 缓存就绪后离线亦可直接复用本地文件。
      hf-repo = "unsloth/Qwen4-35B-A3B-GGUF:UD-IQ4_XS";
      alias = "Qwen4-35B-A3B";
      # 配合下方 ROCR_VISIBLE_DEVICES / HIP_VISIBLE_DEVICES，精确锁定 RX 7900 XTX。
      device = "ROCm0";
      n-gpu-layers = 99;
      ctx-size = 32768;
      flash-attn = "on";
      cache-type-k = "q8_0";
      cache-type-v = "q8_0";
      # 将 11.52 GB Engram 查找表留在内存/NVMe mmap 按需读取，避免撑爆 24G 显存。
      override-tensor = "per_layer_token_embd=CPU";
      lazy-mode = "auto";
      jinja = true;
      # 空闲 5 分钟自动卸载显存，游戏时独显 0 显存占用。
      sleep-idle-seconds = 300;
    };
  };

  systemd.services.llama-cpp = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    # 继承系统代理（Clash Verge 127.0.0.1:7890）以便 -hf 首次拉取 HuggingFace 模型，
    # 并通过 RX 7900 XTX 硬件 UUID（gfx1100）隔离 7900X 核显（gfx1036）。
    environment = config.networking.proxy.envVars // {
      HOME = "/var/lib/llama-cpp";
      XDG_CACHE_HOME = "/var/lib/llama-cpp/cache";
      LLAMA_CACHE = "/var/lib/llama-cpp/cache";
      ROCR_VISIBLE_DEVICES = "GPU-9f438aef800b2b4f";
      HIP_VISIBLE_DEVICES = "0";
    };
    serviceConfig = {
      # 覆盖内置模块默认的 /var/cache/llama-cpp，将模型持久保存在 StateDirectory 中。
      StateDirectory = lib.mkForce [
        "llama-cpp"
        "llama-cpp/cache"
      ];
      CacheDirectory = lib.mkForce null;
      Environment = lib.mkForce [ ];
      # 允许 DynamicUser 访问 /dev/kfd 与 /dev/dri/* GPU 设备。
      SupplementaryGroups = [
        "render"
        "video"
      ];
      # 防止首次下载约 32 GB 模型分片时触发启动超时；缩短失败重试间隔。
      TimeoutStartSec = "infinity";
      RestartSec = lib.mkForce 30;
      # ROCm 与 llama.cpp --fit 需要读取 /proc/meminfo、/proc/cpuinfo 及资源限制调用。
      ProcSubset = lib.mkForce "all";
      SystemCallFilter = lib.mkForce [
        "@system-service @resources"
        "~@privileged"
      ];
    };
  };
}
