# TYPE 打字练习 · 懒猫微服打包仓库

把上游开源项目 [xiaolai/type-review](https://github.com/xiaolai/type-review) 打包成懒猫微服应用，
并发布到喵喵商店。

- 应用包名：`community.lazycat.app.type-review`
- 上游项目：https://github.com/xiaolai/type-review （MIT）
- 打包方式：**静态页面（static site）**，不启动任何容器服务
- 发布目标：**仅喵喵商店**（私有商店），不提交官方商店审核

## 打包形态

TYPE 是一个纯前端应用（SolidJS + Vite），构建后就是一堆静态文件，
所以这里采用懒猫的静态页面打包：

```
lzc-manifest.yml   application.upstreams → file:///lzcapp/pkg/content/
lzc-build.yml      contentdir: ./site
```

安装后懒猫直接把 LPK 里的 content 目录作为站点提供，
应用本身没有后端进程，也不申请任何容器权限。

上游的「站点统计」页依赖 Cloudflare Pages Functions，本地没有该后端，
打开时会提示不可用，属于预期现象，其余功能全部正常。

## 上游源码不入库

上游源码**不保存在本仓库**。本仓库只保存一个版本指针：

```
UPSTREAM.conf
  UPSTREAM_REPO=https://github.com/xiaolai/type-review
  UPSTREAM_COMMIT=33482ed8cdae79a44a2cc97d5005cdc2ea95c19d
```

每次构建时，`build.sh` 在 CI 里按这个 commit 现拉现编：

1. `git fetch --depth 1 origin <commit>` 拉取上游固定 commit（浅克隆，不拉整个历史）
2. 校验 checkout 出的 commit 与 `UPSTREAM.conf` 一致，不一致直接失败
3. 用 pnpm 10 安装依赖并构建（`--ignore-scripts` 跳过上游的 lefthook 钩子）
4. 把 `dist/` 复制到 `site/`，`site/` 就是打包进 LPK 的 content 目录

`upstream/` 与 `site/` 都在 `.gitignore` 里，不会被提交。

## 更新上游版本

1. 改 `UPSTREAM.conf` 里的 `UPSTREAM_COMMIT`（以及 `UPSTREAM_COMMIT_DATE`）
2. 改 `package.yml` 里的 `version`
3. 提交推送，CI 自动重新构建并发布

版本号由本仓库的 `package.yml` 决定（`update.version_source.type: git`），
喵喵商店里已存在同版本时会自动跳过，不会重复上架。

## 目录结构

| 文件 | 作用 |
|------|------|
| `package.yml` | 应用元数据：包名、版本、名称、简介、多语言 |
| `lzc-manifest.yml` | 运行结构：静态站点路由、使用说明 |
| `lzc-build.yml` | 打包配置：内容目录、构建脚本 |
| `build.sh` | 构建脚本：拉上游 → pnpm 构建 → 产出 `site/` |
| `UPSTREAM.conf` | 上游版本指针（仓库地址 + commit） |
| `package-lock.json` | 空锁文件，仅供 CI 的 setup-node 缓存用（仓库本身没有 npm 依赖） |
| `.github/lazycat-action.yml` | LazyCat Action 配置（构建 + 发布喵喵商店） |
| `.github/workflows/lazycat.yml` | CI 工作流 |
| `icon.png` | 应用图标 |

## 本地验证

```bash
./build.sh                      # 产出 site/
lzc-cli project release -o type-review.lpk   # 需要本机装有 lzc-cli
```
