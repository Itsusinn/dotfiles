# iHsin-Blackbox 的 NixOS 配置

这套 Flake 管理一台 x86_64 桌面机。构建目标为 `nixos`，主机名为 `iHsin-Blackbox`，Home Manager 用户为 `ihsin`。在仓库根目录运行 `just` 查看命令列表，运行 `just build` 验证系统构建。

准备重装时，先看[备份清单](#重装前先备份)，再按[恢复步骤](#从空白机器恢复)操作。

## 配置索引

| 要调整的内容 | 配置文件 |
| --- | --- |
| Flake 输入、软件源和模块接入 | [flake.nix](flake.nix) |
| 系统软件包、账户、GPG Agent、Podman、交换空间和内存压力策略 | [configuration.nix](configuration.nix) |
| 内核、Limine、Secure Boot 和 NTFS 挂载 | [system/boot.nix](system/boot.nix) |
| 本地离线推理服务（llama.cpp ROCm） | [system/ai.nix](system/ai.nix) |
| Plasma、SDDM、输入法、音频、字体和 RustDesk | [system/desktop.nix](system/desktop.nix) |
| 网卡、代理、Clash Verge 和 EasyTier | [system/network.nix](system/network.nix) |
| Steam、Gamescope 和 GameMode | [system/gaming.nix](system/gaming.nix) |
| 用户软件包和 Home Manager 模块 | [home.nix](home.nix) |
| Git、Fish（默认）、Nushell、Starship 和 direnv | [home/shell.nix](home/shell.nix) |
| 用户目录、登录自启、Baloo 索引和内存不足通知 | [home/desktop.nix](home/desktop.nix) |
| MangoHud 显示项、显卡选择和帧率上限 | [home/MangoHud.conf](home/MangoHud.conf) |

可复用的系统模块与维护中的软件包位于 [itsusinn-nixpkgs](itsusinn-nixpkgs)。子模块发布和锁文件更新流程见 [AGENTS.md](AGENTS.md)。

## 日常维护

| 命令 | 作用 |
| --- | --- |
| `just` 或 `just --list` | 列出可用命令 |
| `just build` | 只构建系统，不激活、不生成 `result` |
| `just update` | 更新 `flake.lock` 中的 Flake 输入，之后用 `just build` 验证 |
| `just test` | 临时激活，保留下次启动的默认配置 |
| `just switch` / `just boot` | 立即应用并设为默认 / 仅设为下次启动默认，`just reboot` 是 `boot` 的别名 |
| `just clean` | 删除超过 7 天的非当前系统代，减少可回滚的版本 |
| `just gc` | 只回收无引用的 Store 对象，保留各 profile 历史 |
| `just sops-pq` | 将传统 age 接收者迁移到后量子混合密钥 |
| `just sops` | 编辑 `secrets.yaml` 中的 EasyTier 配置 |

`switch` 和 `boot` 接受可选的英文提交信息。先检查 `git diff` 与 `git diff --cached`。构建会使用已跟踪文件的工作区内容，传入信息后只在部署成功且暂存区未变化时提交全部已暂存变更。Limine 最多显示最近 3 个系统代，独立于 7 天的历史清理策略。

## 重装前先备份

Git 能还原系统配置、软件包版本和已加密的文件。要恢复原来的身份、数据和登录状态，还需要以下内容。将敏感备份加密并与仓库分开保管，确认在旧机器不可用时仍能解密。

| 仓库外状态 | 需要保存或重建的内容 |
| --- | --- |
| 仓库本身 | 核对 `git status -sb` 和 `git submodule status`。远端克隆不包含本地未推送的提交和未提交的修改。保存要恢复的分支、提交及工作文件。 |
| sops-nix | 备份与 `secrets.yaml` 匹配的 `/var/lib/sops-nix/key.txt`。新生成的 age 私钥无法解开旧密文。缺失时需要用已有授权密钥恢复，或重新配置 EasyTier。 |
| Secure Boot | 保存 `/var/lib/sbctl/` 下的签名密钥、证书和状态。另行记录 UEFI 注册情况、Windows 启动项及必要的磁盘恢复密钥。固件中的信任数据库不会随文件一起恢复。 |
| 本地账户与网络 | 准备设置 root 和 `ihsin` 的密码。保存需要的 NetworkManager 连接配置或准备重新连接。系统代理依赖本机 `127.0.0.1:7890`，另存 Clash Verge 的订阅、规则和配置，检查 `~/.local/share/io.github.clash-verge-rev.clash-verge-rev/` 和 `~/.config/io.github.clash-verge-rev.clash-verge-rev/`。 |
| KWallet | 同时备份 `~/.local/share/kwalletd/` 和 `~/.config/kwalletrc`。请另行保管原钱包密码，重设 Linux 账户密码不会更改已有钱包的密码。 |
| RustDesk | 备份 `~/.config/rustdesk/`，尤其是 `RustDesk.toml` 和 `RustDesk2.toml`。系统服务在启动时从桌面账户同步这两个文件。配置丢失时需要在 GUI 中重新设置并核对设备身份、中继和无人值守访问。 |
| 桌面与开发 | 保存个人目录、项目和未推送的分支。按需备份 KDE 布局、fcitx5 用户词库、浏览器资料、编辑器扩展、`~/.cc-switch/`、SSH/GPG 身份及 Android 签名材料。准备重新登录 GitHub CLI、应用账户和开发工具。 |
| 容器与游戏 | 另存 Podman 卷和数据库一致性备份、Steam 本地存档、游戏库和自定义 Proton 前缀。保留原 UID/GID 与 rootless 容器的属主映射，避免递归改写容器存储的属主。 |

## 从空白机器恢复

以下步骤假定从 NixOS 安装介质以 UEFI 模式启动，使用 root shell，目标根分区已挂到 `/mnt`，EFI 分区已挂到 `/mnt/boot`。分区和格式化需要根据实际磁盘决定。保留现有 Windows 分区时不要格式化其 EFI 或数据分区。

### 1. 取得要恢复的版本

准备可用的网络、Git 和支持 Flake 的 Nix。安装环境应能独立访问 GitHub 和所需缓存。优先使用包含本地提交的备份。若目标版本已推送，可运行以下命令。

```bash
git clone --recurse-submodules https://github.com/Itsusinn/dotfiles.git /mnt/etc/nixos
cd /mnt/etc/nixos
git submodule status
lsblk -f
findmnt /mnt
findmnt /mnt/boot
```

如果从备份恢复，在仓库内运行 `git submodule update --init --recursive` 取回匹配的子模块。首次安装保留已有的 `flake.lock`。主 Flake 从锁定的 GitHub 版本加载个人软件仓库。

### 2. 对照硬件调整配置

- 硬件或分区改变时，用 `nixos-generate-config --root /mnt --dir /tmp/blackbox-hardware` 生成候选配置。比较并按需更新 [hardware-configuration.nix](hardware-configuration.nix)，重点检查根分区、EFI、initrd 和数据盘。不要覆盖 [configuration.nix](configuration.nix)。
- 在 [system/boot.nix](system/boot.nix) 核对 Zen 4 内核、Windows EFI 分区 GUID、两个 NTFS 挂载点和 `tmpfiles` 路径。若没有原数据盘，一并移除对应挂载、覆盖项和目录规则。`/home/ihsin/drive` 的设备来自硬件配置。
- 在 [system/network.nix](system/network.nix) 核对网卡名、Wake-on-LAN、代理及 EasyTier 地址。新旧机器同时在线时避免重复使用相同的网络身份和地址。
- 在 [home/MangoHud.conf](home/MangoHud.conf) 核对 MangoHud 的 GPU PCI 地址和帧率上限。原配置针对 RX 7900 XTX 与 240 Hz 显示器。
- 当前配置在 SDDM 等待密码登录，启用了 RustDesk 系统服务并关闭了系统防火墙。首次启动前在 [桌面配置](system/desktop.nix) 和 [网络配置](system/network.nix) 核对这些选择是否适合目标环境。

### 3. 准备密钥并安装

在安装前将备份的 age 私钥恢复到目标系统的 `/mnt/var/lib/sops-nix/key.txt`，属主为 root，权限为 `0600`。将 sbctl 备份恢复到 `/mnt/var/lib/sbctl/`，保留原权限。不要将私钥放入仓库或 Nix 表达式。

Limine 已启用 Secure Boot，当前配置不会自动生成和注册密钥。若更换主板或丢失原签名密钥，先规划新密钥注册和 Windows 信任链。缺少可用的签名环境时可先在目标配置中关闭 `boot.loader.limine.secureBoot.enable` 并配合固件设置完成初装，待签名和信任关系就绪后重新启用、部署并验证。

确认挂载点和密钥就绪后，在仓库根目录执行。Flake 只会纳入 Git 跟踪的文件，新增配置文件要先单独 `git add`。

```bash
nix --extra-experimental-features 'nix-command flakes' flake check --no-build
nixos-install --root /mnt --flake .#nixos
nixos-enter --root /mnt -c '/nix/var/nix/profiles/system/sw/bin/passwd ihsin'
```

按安装器提示设置 root 密码。为 `ihsin` 设置的密码用于 SDDM 登录、解锁屏幕和 `sudo`。恢复用户数据时，先核对目标账户的 UID/GID。原机为 `1000:100`，Podman 的 subordinate UID/GID 均从 `100000` 起分配 `65536` 个。尽量在首次桌面登录前恢复钱包和 RustDesk 配置，避免首次启动生成新状态。

### 4. 首次启动后验收

```bash
id ihsin
sudo sbctl status
systemctl --failed
systemctl is-active home-manager-ihsin.service easytier-default.service rustdesk.service
rustup show active-toolchain
```

- 在有本地控制台时，从另一台设备连接 RustDesk，确认能看到 SDDM、操作鼠标和键盘，并在登录 Plasma 后重新连接。切换用户只能测试登录界面，冷启动后也要单独验证。确认可用前保留原系统代。
- 通过 SDDM 输入账户密码登录后，检查 KDE 原生 PAM 能否解锁 KWallet 并读取旧条目。若钱包密码与登录密码不同，请使用原钱包密码解锁，按需在 KWalletManager 中修改。
- 验证中文输入、音频、网络和 EasyTier。
- 恢复 Clash Verge 配置，确认本机代理可用。补齐 GitHub CLI 和其他应用的登录。恢复 RustDesk 设置后，如需重新同步，确保有本地控制台再重启对应服务。
- Home Manager 安装 `rustup`，工具链要单独安装。原机默认版本为 `1.99.1`，另装有 `stable` 和 `nightly`。按项目恢复所需组件、目标平台、Android SDK、容器和游戏库。
- 若从安装环境的 `/etc/nixos` 部署，保留所做的硬件调整并在用户目录准备可写工作副本。用普通用户在该副本执行后续的 Git 与 `just` 操作。

## PengVIn（可选）

独立 flake 位于 `~/Games/pengvin`，重装前请单独备份。进入该目录后运行 `nix run .` 安装，或用 `nix develop` 进入维护环境。Home Manager 保留 Distrobox，供 Plasma 菜单在 flake 环境外调用。脚本用 Podman 和 Distrobox 创建 Arch Linux 容器 `pengvin`，安装 AMD Vulkan 驱动和 Radicle，随后从 [PengVIn 仓库](https://radicle.network/nodes/oak.radicle.garden/rad%3Az2K8fticzSEZb5PF9YDFk2GHY3V3b) 拉取并运行上游安装脚本。首次运行按提示创建 Radicle 身份，编译完成后从应用菜单启动。

Distrobox 默认共享宿主机家目录，上游脚本可读写其中的文件。容器、`~/.radicle` 中的身份与仓库、PengVIn 的用户数据均独立于 Nix 系统代。重装前单独安全备份身份密钥，勿提交到 Git。需要排查时运行 `distrobox enter -n pengvin -- /bin/bash`。

## Git 签名与 SSH 密钥

Git 默认用 OpenPGP 签署提交和标签，按 Git 邮箱 `sun@ihsin.dev` 选择密钥。部署后先恢复匹配的 GPG 私钥，再执行 `gpg --list-secret-keys sun@ihsin.dev`。如果没有旧密钥，运行以下命令并在 KDE 弹窗中设置口令。

```bash
gpg --quick-generate-key 'iHsin <sun@ihsin.dev>' ed25519 sign 2y
```

在密钥就绪前，默认签名会使提交和打标签失败。离线备份私钥及吊销证书。要在 GitHub 上验签，用 `gpg --armor --export sun@ihsin.dev` 导出公钥并添加到 GitHub 账户。提交后用 `git verify-commit HEAD` 检查签名。

GPG Agent 将口令缓存在内存中，空闲 8 小时或累计 24 小时后过期。缓存期间，同一用户下的进程可请求签名。可用 `gpgconf --reload gpg-agent` 清空内存缓存。

若希望登录 Plasma 后自动解锁签名密钥，部署后重新登录，在首次签名的 Pinentry 弹窗中勾选“保存到密码管理器”并输入一次口令。KWallet 解锁后，GPG 可从钱包取回口令。清空内存缓存不会删除钱包中的口令。若要恢复手动输入，先在 KWalletManager 中删除该密钥的口令条目，再清空 GPG Agent 缓存。

SSH 登录密钥仍由用户管理。若要迁入 SOPS，可用 `just sops` 将私钥作为 YAML 多行字符串写入 `ssh_main`，保留末尾换行。再在 `configuration.nix` 的 `sops` 块中声明 `secrets.ssh_main = { owner = "ihsin"; mode = "0400"; };`，部署后在对应 SSH 主机的配置中指定 `IdentityFile /run/secrets/ssh_main`。验证登录后再处理旧文件。系统级 sops-nix 负责解密，无需复制 root 的 age 私钥。

## SOPS 后量子迁移

针对只有一个传统 age 接收者的旧配置，在本机终端执行一次 `just sops-pq`。先离线备份原有的 `/var/lib/sops-nix/key.txt`，确保两个 SOPS 文件没有未提交的改动。迁移需要 sudo 和支持 `age-keygen -pq` 的 age。

命令在 root 的密钥文件中保留旧身份用于回滚，追加 ML-KEM-768 + X25519 混合身份。它会轮换数据密钥，用混合公钥重新加密 `secrets.yaml`，验证解密后同步更新 `.sops.yaml`。若在生成密钥后中断，重试会复用混合身份。若只有一个仓库文件已替换，先从同一提交恢复这两个文件再重试。

迁移后立即重新离线备份完整的 `key.txt`，执行 `just build`，将 `.sops.yaml` 与 `secrets.yaml` 一起提交。历史提交仍含传统密文。要保护曾经存入历史的 EasyTier 凭据，还需协调各节点轮换凭据。
