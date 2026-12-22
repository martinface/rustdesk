# MyRust (RustDesk 二次开发) 维护指南

本项目基于 `rustdesk/rustdesk` 官方稳定版 Release Tag **`1.5.5`** 分叉定制，目标是：
- 所有特有功能尽量放在独立目录/模块中，官方文件只留极小的 Hook；
- 每次官方发布新版本后，通过 **`rebase`（默认）** 轻松将定制提交重放到最新 Release 上。

---

## 1. 仓库与分支结构

- `origin`: `git@github.com:martinface/rustdesk.git`（你的 Fork）
- `upstream`: `https://github.com/rustdesk/rustdesk.git`（官方源）
- `master`: 官方纯净镜像，**不要直接在这里提交定制代码**
- `custom/main`: MyRust 定制主分支（当前基线标签 `custom-base-1.5.5`）
- `custom/feat-<name>`: 开发单个特有功能的临时分支
- `upgrade/<version>`: 升级官方版本时的临时测试分支

已启用的 Git 防冲突配置：
- `rerere.enabled = true`：自动记住历史冲突解法，下次 rebase 自动复用
- `rerere.autoupdate = true`：自动暂存 rerere 解决的冲突
- `merge.conflictstyle = zdiff3`：冲突标记同时显示 base / ours / theirs，更容易判断怎么改

---

## 2. 目录隔离规范

| 定制类型 | 存放路径 | 说明 |
| --- | --- | --- |
| 默认配置（本地敏感值） | `custom/config/.env.local` | 已被 `custom/config/.gitignore` 忽略，**不要提交真实 Key 到公开 Fork** |
| 配置模板 | `custom/config/.env.example` | 可安全提交到 Git |
| Rust 定制模块 | `src/custom/`（`mod.rs`, `config.rs` 等） | 后续按功能拆分子模块，用最小 Hook 挂载到 `src/` |
| Flutter 定制配置 | `flutter/lib/custom/brand_config.dart` | 集中存放品牌名 `MyRust` 与 UI 显隐开关 |
| 品牌资源 | `custom/branding/` | 图标、Logo 源图集中管理 |
| 同步脚本 | `scripts/sync_upstream.sh` | 检查官方新版 & 创建临时升级分支 |

### Commit 前缀约定
- `[custom:branding]` 界面/品牌定制
- `[custom:config]` 网络/服务器默认配置
- `[custom:core]` Rust 核心功能修改
- `[sync]` 官方版本同步相关

查看相对官方的全部改动：
```bash
git log --oneline custom-base-1.5.5..HEAD
git diff --stat custom-base-1.5.5..HEAD
```

---

## 3. 升级官方新版本流程（默认 Rebase）

```bash
# 1. 检查有没有比 custom-base-1.5.5 更新的官方 Release
./scripts/sync_upstream.sh --check

# 2. 假设官方发布了 1.5.6，在临时分支 upgrade/1.5.6 上执行 rebase
./scripts/sync_upstream.sh --tag 1.5.6

# 3. 如有冲突，解决后继续：
#    git add <文件> && git rebase --continue

# 4. 更新子模块并验证编译
git submodule update --init --recursive

# 5. 验证通过后合回 custom/main 并更新基线标签
git checkout custom/main
git merge --ff-only upgrade/1.5.6
git tag -f custom-base-1.5.6 1.5.6
git branch -d upgrade/1.5.6

# 6. 推送到你的 Fork（rebase 后需使用 --force-with-lease）
git push origin custom/main --force-with-lease
git push origin custom-base-1.5.6
```

---

## 4. 本机 macOS 构建环境版本（针对 RustDesk 1.5.5）

从 `.github/workflows/flutter-build.yml` 确认到的 macOS 精确版本：
- **Rust**：`1.81`（macOS 上 `cidre` 依赖需要 1.81）
- **Flutter**：
  - Apple Silicon (`arm64`)：`3.44.9`（避免 3.24.5 的输入法崩溃问题）
  - Intel (`x86_64`)：`3.24.5`
- **子模块**：首次构建前必须执行 `git submodule update --init --recursive`（拉取 `libs/hbb_common`）
- **注入本地配置**：
  ```bash
  set -a && source custom/config/.env.local && set +a
  ```

---

## 5. 自建 API 服务器说明

可以在运行 `hbbs`/`hbbr` 的同一台服务器 `187.53.81.136` 上再部署一个开源 RustDesk API 服务（默认端口通常为 **`21114`**，与 `hbbs` 的 `21116` 和 `hbbr` 的 `21117` 互不冲突）：
- 常见开源实现（Docker 部署）：`lejianwen/rustdesk-api`
- 若有域名，建议通过 Nginx/Caddy 套 HTTPS 反向代理到 `127.0.0.1:21114`
- 搭好后把地址填进 `custom/config/.env.local` 的 `RUSTDESK_CUSTOM_API_SERVER`（例如 `https://api.example.com` 或 `http://187.53.81.136:21114`）
