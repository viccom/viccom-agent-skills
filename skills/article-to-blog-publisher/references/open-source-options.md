# 开源博客方案与 GitHub Pages 部署参考

## 默认方式与迁移时机

本技能默认由 Agent 直接整编文章并创作纯静态 HTML/CSS，不编写生成程序、不引入运行时依赖。适合把若干篇文章整理成带首页/分类/归档/双端阅读的个人博客，直接托管到 GitHub Pages 与 WorkBuddy。

当出现以下需求时，可考虑迁移到成熟的开源静态博客框架（迁移属于另起项目，不在本技能范围内）：

| 方案 | 优势 | 适合场景 |
|---|---|---|
| Hugo + PaperMod / Stack | 单二进制、构建最快、分类/归档/标签/多语言内置、400+ 主题 | 长期维护、文章量上百、追求性能与 SEO |
| Zola + tabi | Rust 单二进制、Tera 模板、可全关 JS、Lighthouse 满分、内置搜索索引 | 偏爱简洁模板与无障碍、几乎零 JS |
| Hexo + Fluid / Butterfly | 中文主题生态最大、配置直观、分类/归档开箱即用 | 中文博客、需要丰富主题定制 |
| Astro + 博客主题 | 默认零 JS、组件化扩展 | 需要自定义交互组件 |
| Valaxy | Vue 3 博客框架，文章/标签/分类/归档/RSS 内置 | 喜欢 VitePress 风格但要有博客能力 |

资料调研时间：2026-12；框架星量级：Hugo ~91k、Astro ~65k、Hexo ~42k、Zola ~18k、VitePress ~19k。

## GitHub Pages 部署要点

1. **用户站点优先**：`<username>.github.io` 仓库的内容服务根域名；同名项目仓库的 `username.github.io/<repo>/` 会被用户站点同路径覆盖。若希望博客就是个人主页，推送到 `<username>.github.io` 仓库根目录；若希望作为子站，放到用户站点仓库的 `<slug>/` 子目录，或推送独立仓库的 `gh-pages` 分支。
2. **自定义域 CNAME**：仓库根目录的 `CNAME` 文件决定自定义域。文件存在但域名已失效时，所有 `username.github.io/*` 会 301 到失效域名并出现 404；确认域名不再使用后，删除该文件并推送，等待 Pages 重建（状态 `built`）再验证。
3. **构建等待**：推送后 `gh api repos/<owner>/<repo>/pages --jq '{status,url}'` 查询，状态为 `built` 后再用 curl 验证 HTTP 200 与页面标题。
4. **子路径**：项目页若用 Hugo/Hexo/VitePress 等框架，须配置 `baseURL` / `root` / `base` 为 `/<repo>/`，否则资源 404。
5. **覆盖风险**：若用户站点由 Hexo 等工具全量重新生成推送，手动加入的子目录可能被清空；保留本地站点目录作为底稿以便恢复。
6. **配额**：站点 ≤ 1 GB、软带宽 100 GB/月、构建超 10 分钟超时、每小时最多 10 次构建（自定义 Actions 不适用最后一项）。

## 已验证的本机环境参考

- `gh` CLI 已登录（scopes 含 `repo`、`workflow`），可直接 `gh repo create`、`gh api`、`git push`。
- 本技能产出纯静态 HTML/CSS，无需安装 Hugo / Node / Hexo，也无需任何构建步骤。
