{ config, ... }:

{
  programs.fake-windows.enable = true;
  networking.firewall.enable = false;
  networking.hostName = "iHsin-Blackbox";
  networking.networkmanager = {
    enable = true;
    dhcp = "dhcpcd";
  };
  networking.interfaces."enp14s0" = {
    useDHCP = true;
    wakeOnLan.enable = true;
  };
  networking.proxy.default = "http://127.0.0.1:7890";
  networking.proxy.noProxy = "127.0.0.1,localhost,::1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12,.local,.lan";

  programs.clash-verge = {
    enable = true;
    autoStart = true;
    tunMode = true;
    serviceMode = true;
  };

  # EasyTier 的配置只在激活时由 sops-nix 填入机密。
  sops = {
    templates."easytier-config.toml" = {
      content = ''
        hostname = "ihsin-linux"
        listeners = [
          "quic://0.0.0.0:11010"
        ]
        ipv4 = "192.168.233.1/24"
        [network_identity]
        network_name = "${config.sops.placeholder.easytier-network-name}"
        network_secret = "${config.sops.placeholder.easytier-network-secret}"

        [[peer]]
        uri = "${config.sops.placeholder.easytier-private-peer-1}"

        [[peer]]
        uri = "${config.sops.placeholder.easytier-private-peer-2}"

        [[peer]]
        uri = "${config.sops.placeholder.easytier-private-peer-3}"

        [flags]
        dev_name = "easytier"
      '';
      owner = "root";
    };
    secrets = {
      easytier-network-name = {
        owner = "root";
      };
      easytier-network-secret = {
        owner = "root";
      };
      easytier-private-peer-1 = {
        owner = "root";
      };
      easytier-private-peer-2 = {
        owner = "root";
      };
      easytier-private-peer-3 = {
        owner = "root";
      };
    };
  };
  services.easytier.enable = true;
  services.easytier.instances = {
    default = {
      enable = true;
      configFile = config.sops.templates."easytier-config.toml".path;
    };
  };
}
