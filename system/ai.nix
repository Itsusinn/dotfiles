{ pkgs, ... }:

{
  # 本地离线推理与翻译服务（Ollama + Mesa RADV Vulkan，复用系统图形驱动，
  # 避免引入庞大的 ROCm 闭包）。
  # 本机无 impermanence，/ 与 /var 位于同一块 915 GiB 持久化 ext4 分区，
  # 默认 /var/lib/ollama（由 systemd StateDirectory 持久化）即落在持久盘。
  services.ollama = {
    enable = true;
    package = pkgs.ollama-vulkan;
    host = "127.0.0.1";
    port = 11434;
    home = "/var/lib/ollama";
    modelsDir = "/var/lib/ollama/models";

    environmentVariables = {
      # 显式开启 Vulkan（nixpkgs 的 ollama-vulkan 未包装二进制设置该变量）。
      OLLAMA_VULKAN = "1";
      # 仅暴露 RX 7900 XTX（1002:744c），避免触及 7900X 核显或软件光栅设备。
      MESA_VK_DEVICE_SELECT = "1002:744c!";
      # 空闲 5 分钟自动卸载模型释放显存，避免游戏时占用独显显存。
      OLLAMA_KEEP_ALIVE = "5m";
      # 放行 Firefox 翻译扩展与本地回环跨域请求。
      OLLAMA_ORIGINS = "moz-extension://*,http://localhost:*,http://127.0.0.1:*";
      OLLAMA_FLASH_ATTENTION = "1";
    };
  };
}
