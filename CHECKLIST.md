# NixOS 配置工程准则与验收门禁 (CHECKLIST)

本文件为本仓库的**最高工程规范与变更验收门禁**；硬件实测基线与切斯特顿栅栏决策录见 [NOTES.md](NOTES.md)，日常导航与命令见 [README.md](README.md)。

---

## 1. 核心工程准则

1. **切斯特顿栅栏（Chesterton's Fence）**：删除或重构任何非显然硬件/上游规避配置前，必须先核对 Git 历史、实机运行状态、锁定 nixpkgs 源码及 [NOTES.md](NOTES.md) ADR，证实其触发条件已消失后方可移除。
2. **功能等价（Functional Parity）**：重构不得无故削减既有开发工具链、桌面工作流、快捷键或硬件可靠性。
3. **地道声明式（Idiomatic NixOS）**：不为匹配上游默认值的选项编写冗余赋值，不用手写脚本替代原生 NixOS 模块；仅在偏离默认值或规避上游缺陷时显式声明并注明理由。
4. **循证调优（Evidence-Based Tuning）**：电源、内核、ZRAM、存储参数必须基于实机测量与上游代码核验，禁止 Cargo-Cult 玄学调参或相互冲突的后台守护进程。

---

## 2. 目录与四层架构约定（升级版 H0）

核心判定准则（H0）：**「换一台硬件不同的电脑，这行配置是否会失效、有害或无意义？」**——是则必须收口在主机层，否则归入通用模块层。

- **Layer 0 — 入口与构建门禁**：`flake.nix` + `.gitignore`
  - 平台由主机 `hardware-configuration.nix` 的 `nixpkgs.hostPlatform` 模块化声明，不写遗留 `system =` 参数；导出 `formatter` 统一 `nixfmt`；同时维护 `sv8` 与 `template` 求值目标。
- **Layer 1 — 主机层（`hosts/<host>/`）**
  - `default.nix`：主机标识（`networking.hostName`、`system.stateVersion`）、模块导入与极简形态声明（笔记本仅加 `my.hardware.isLaptop = true;`，高分屏按需加 `services.xserver.dpi`）。
  - `hardware-configuration.nix`：纯 `nixos-generate-config` 生成产物，不混写业务逻辑。
  - `<host>.nix`（如 [hosts/sv8/sv8.nix](hosts/sv8/sv8.nix)）：**仅放本机硬件驱动、内核参数、设备节点与专属硬件规避**。
- **Layer 2 — 通用领域模块层（`modules/`）**
  - 按单一内聚职责拆分，**不再设 `<150` 行人为上限**，统一由 [modules/default.nix](modules/default.nix) 聚合。
  - 目标模块布局：`options.nix`、`base.nix`、`dev.nix`、`neovim.nix`、`terminal.nix`、`desktop-dwm.nix`、`appearance.nix`、`fonts.nix`、`power.nix`、`services.nix`、`apps.nix`。
- **Layer 3 — 资产、脚本与文档层**
  - `pkgs/`：Suckless 源码配置（`dwm`、`dmenu`、`slstatus` 模板）。
  - `scripts/`：独立脚本；桌面脚本通过 `pkgs.writeShellApplication` 注入依赖并在构建期自动执行 `shellcheck`。
  - `dotfiles/`：Neovim Lua 声明式打包注入；`alacritty` / `fastfetch` / `mpv` / `zathura` 采用幂等软链；`Code/settings.json` 保持可写以兼容 VS Code 图形界面修改。
  - `docs/`：面向使用的专项活手册；[README.md](README.md) 为唯一总览入口；[NOTES.md](NOTES.md) 仅维护硬件基线与活跃 ADR。

---

## 3. 命名、格式与注释规范

- **命名与格式**：模块与文档文件名统一小写 kebab-case（根文档与 `docs/` 既有全大写手册除外）；所有 `.nix` 必须通过 `nixfmt`；全部文本文件统一 UTF-8 且仅使用 **LF（`\n`）** 换行。
- **单一事实来源**：跨模块共享的用户名与主机参数收口于 `my.user` 与 `my.*`（`options.nix`），杜绝分散硬编码与无消费者死选项。
- **Why-only 注释**：只写「为什么」（硬件怪癖、非默认覆盖、上游 Bug 编号或实测权衡）；**禁止**翻译 Nix 语法的 What 注释、强制四行模板文件头、`可改：` 取值表、`[TEST]`/`[RISK]` 标签，以及强制每次小改动追加 `NOTES.md` 日记。

---

## 4. 不可逾越的硬红线（Hard Invariants）

1. **安全与运维红线**
   - 本仓库为公开仓库：**严禁提交 SSH 密钥、`authorized_keys`、Token、密码或主板序列号**。
   - `system.autoUpgrade` 保持关闭，所有系统更新均由用户显式执行。
   - **光驱刻录安全 C0**：禁止任何自动化脚本或 AI 向 `/dev/sr0` 写入数据；用户手动刻录须免 `sudo`（`cdrom` 组）并配合 `systemd-inhibit` 防休眠（详见 [docs/DVD-BURNING.md](docs/DVD-BURNING.md)）。
2. **NixOS 与 X11 硬约束**
   - **严禁将 `dwm` 加入 `environment.systemPackages`**（须通过 `windowManager.dwm.package` 源码覆写注入）。
   - **严禁同时启用 `services.xserver.synaptics.enable = true` 与 `services.libinput.enable = true`**（NixOS 硬断言互斥；须沿用 [NOTES.md](NOTES.md) ADR-03 共存方案）。
   - 新增任何文件前必须先 `git add`，否则 Flake 纯求值找不到文件；临时构建一律加 `--no-link`，严禁在仓库残留 `result` 软链。
3. **用户硬保留项（不可擅自改动或删除）**
   - [modules/services.nix](modules/services.nix) 中已注释的 `programs.clash-verge` 代码块须原样保留，**严禁修改或取消注释**。
   - 保留 [wallpapers/Kurisu.png](wallpapers/Kurisu.png) 作为桌面壁纸资产。
   - 保留独立救援编辑器 `vim`（`viAlias = false` / `vimAlias = false`）与纯 Nix 无 Mason 的声明式 Neovim；保留既有开发工具链与日常应用不回归。

---

## 5. 变更验收门禁（Acceptance Checklist）

每次修改配置后、提交或 `switch` 前，须依次通过以下检查：

```bash
# 1. 双主机 Flake 静态求值检查（验证 sv8 与 template 零本机污染）
nix flake check --no-build

# 2. 完整构建 sv8 toplevel（不产生 result 软链）与 template 派生求值
nix build --no-link .#nixosConfigurations.sv8.config.system.build.toplevel
nix eval --raw .#nixosConfigurations.template.config.system.build.toplevel.drvPath

# 3. Nix 格式检查（flake 导出 formatter 后执行 `nix fmt -- --check .`；此前可用 `nixfmt --check`）
nix fmt -- --check .

# 4. 仓库卫生：无 result 软链、无 CRLF 换行
test ! -e result
! grep -rn $'\r' --exclude-dir=.git --exclude='*.png' .

# 5. 通用层零本机污染防回潮门禁（关键字审计 + template 语义断言）
! grep -rniE 'cf-sv8|panasonic|uhd 620|3151:3020|yichip|chrome-opaque-gap|1920x1200|BAT1|sv8_' modules/ dotfiles/
nix eval --impure --expr '
  let f = builtins.getFlake (toString ./.);
      t = f.nixosConfigurations.template.config;
  in assert !t.my.hardware.isLaptop;
     assert !t.services.tlp.enable;
     assert t.services.libinput.enable;
     assert t.services.xserver.dpi == 96;
     "template-purity-ok"
'
```

- [ ] 上述 5 项门禁命令全部通过，且新增/修改的 Markdown 相对路径链接零失效。
- [ ] 修改 `hosts/sv8/` 或系统关键服务时，先执行 `sudo nixos-rebuild test --flake .#sv8` 实机验收，确认无误再 `rebuild`（`switch`）。
- [ ] 若新增或变更非显然硬件/上游规避逻辑，同步更新 [NOTES.md](NOTES.md) 对应 ADR。
