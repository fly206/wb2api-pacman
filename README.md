# wb2api-pacman-repo

用 GitHub Actions 自动跟踪 [misakano7545/workbuddy2api-panel](https://github.com/misakano7545/workbuddy2api-panel) 的新版本、编译 Arch Linux 包，并生成 pacman db 仓库发布到 GitHub Pages（`gh-pages` 分支）。

## 目录结构

```
.
├── .github/workflows/build-repo.yml   # 检测更新 → makepkg → repo-add → 发布 gh-pages
├── pkgbuild/workbuddy2api-panel/
│   ├── PKGBUILD                       # 参考 AUR 现有 PKGBUILD
│   ├── .SRCINFO
│   ├── workbuddy2api-panel.service
│   ├── workbuddy2api-panel.sysusers
│   └── workbuddy2api-panel.tmpfiles
├── scripts/
│   ├── update-pkgbuild.sh             # 改 pkgver/pkgrel、updpkgsums、生成 .SRCINFO
│   └── make-repo.sh                   # repo-add 生成 wb2api.db / wb2api.files
├── pacman.conf.example                # 客户端配置示例
└── .gitignore
```

## 工作流做了什么

`build-repo.yml`：

1. 在 `archlinux:base-devel` 容器里装好 `go`、`pacman-contrib` 等工具。
2. 用 `git ls-remote --tags` 取上游最新 `v*` 标签（按版本号排序），与 PKGBUILD 里的 `pkgver` 对比。
   - 定时触发（每天 04:23 UTC）：版本没变就跳过。
   - 手动 `workflow_dispatch`：无论版本是否变化都重新构建。
3. 版本变化时更新 `pkgver`（`pkgrel` 归 1）、`updpkgsums`、重新生成 `.SRCINFO`。
4. 以非 root 用户 `builder` 运行 `makepkg --noconfirm --cleanbuild --force`。
5. `repo-add` 生成 `wb2api.db.tar.gz` / `wb2api.files.tar.gz`，并复制成真实文件 `wb2api.db` / `wb2api.files`（GitHub Pages 不支持符号链接）。
6. 通过 `peaceiris/actions-gh-pages` 推送到 `gh-pages` 分支（`force_orphan: true`，只保留最新一次发布，避免仓库膨胀）。
7. 构建成功后把更新后的 `PKGBUILD` / `.SRCINFO` 提交回默认分支（失败则不提交，下次会重试同一版本）。

## 首次启用（推送到 GitHub 后）

1. 建一个 **public** 仓库并推送本目录（私有仓库用 GitHub Pages 需要付费套餐）。
2. **Settings → Actions → General → Workflow permissions** 选 **Read and write permissions**（工作流需要 push `gh-pages` 和提交 PKGBUILD）。
3. **Actions → Build pacman repo → Run workflow** 手动跑一次，等待成功。
4. **Settings → Pages → Build and deployment**：Source 选 **Deploy from a branch**，Branch 选 `gh-pages` / `/ (root)`。
5. 稍等片刻，验证 `https://<OWNER>.github.io/<REPO>/x86_64/wb2api.db` 可访问。

## 客户端配置

在 `/etc/pacman.conf` 末尾加入（见 `pacman.conf.example`）：

```ini
[wb2api]
SigLevel = Optional TrustAll
Server = https://<OWNER>.github.io/<REPO>/$arch
```

然后：

```bash
sudo pacman -Sy
sudo pacman -S workbuddy2api-panel
```

## 注意

- **未做包签名**：`SigLevel = Optional TrustAll` 表示不校验签名，只适合自用/信任来源的场景。需要签名的话，后续在 secrets 里放 GPG 私钥，并给 `makepkg` / `repo-add` 加 `--sign`，客户端改用 `pacman-key --lsign-key`。
- **只发布最新版本**：`force_orphan` 每次重建 `gh-pages`，旧版本包会被替换。
- **仅 x86_64**：GitHub Actions 免费 runner 是 x86_64，PKGBUILD 里的 `arch` 列表保留了上游的全部架构，但实际只产出 x86_64。
- **上游要求 `go >= 1.26.10`**（`go.mod`）：依赖 Arch 容器里的最新 `go` 包；如果 Arch 仓库的 go 版本低于它，构建会失败，需要等 Arch 更新或改用 `golang-bin` 等方案。
- **上游已停更风险**：`misakano7545/workbuddy2api-panel` 最后 push 为 2026-12-17，之后若不再发版，定时任务会一直跳过。
- GitHub Pages 限制：站点软上限 1GB、单文件 100MB、月流量 100GB。

## 本地静态检查

```bash
bash -n scripts/*.sh pkgbuild/workbuddy2api-panel/PKGBUILD
python3 -c "import yaml,sys; yaml.safe_load(open('.github/workflows/build-repo.yml'))"
```
