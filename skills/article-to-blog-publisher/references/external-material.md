# 外部资料（Markdown/公众号导出）提取与嵌入规范

## 一、大文件 Markdown 的读取（内嵌 base64 图片）

公众号导出的 .md 常把图片内嵌为 `data:image/png;base64,...`，单文件可达数 MB，直接 Read 会超限。处理流程：

```python
import re, base64, os
src = open('原文.md', encoding='utf-8').read()
os.makedirs('extracted/<slug>', exist_ok=True)
imgs = re.findall(r'data:image/(\w+);base64,([A-Za-z0-9+/=]+)', src)
for i, (fmt, data) in enumerate(imgs, 1):
    ext = 'jpg' if fmt in ('jpeg', 'jpg') else fmt
    open(f'extracted/<slug>/img-{i}.{ext}', 'wb').write(base64.b64decode(data))
text = re.sub(r'data:image/\w+;base64,[A-Za-z0-9+/=]+', '[图片占位]', src)
open('extracted/<slug>/article-text.md', 'w', encoding='utf-8').write(text)
```

得到干净文本后正常 Read/整编；图片按出现顺序编号，与文本中的 `[图片占位]` 位置一一对应。

## 二、图片分类（哪些留、哪些删）

逐张查看图片内容后分类：

| 类型 | 处理 |
|---|---|
| 公众号头图/banner、平台 logo、分隔装饰小图 | 删 |
| 文末二维码、作者推广卡、联系方式卡 | 删（运营引导） |
| 「推荐阅读」区块及配图 | 删 |
| 文章题图/封面插画 | 保留 → `posts/<slug>/images/cover.*` |
| 正文配图、数据图表、产品截图 | 保留 → 语义化命名，如 `hex-model.png`、`nanowork.png` |

**只保留正文实际引用的图**，禁止为了「看起来完整」保留装饰图。

## 三、嵌入文章页

1. 图片放 `posts/<slug>/images/`，页面内用相对路径 `images/<name>.<ext>`（`posts/<slug>/` 同级），不要放 `assets/`。
2. 嵌入用 figure 结构，并标注图源：

```html
<figure class="figure"><img src="images/hex-model.png" alt="图片内容概述"><figcaption>图题（图源：雷峰网）</figcaption></figure>
```

3. `figure` 插在原文对应位置（按 `[图片占位]` 所在段落之间），不打乱段落顺序。
4. 需要在 `<style>` 中补 figure 样式（已有站点的文章页是内联 CSS，直接追加；与暖纸色基线一致）：

```css
.figure { margin: 34px 0 38px; }
.figure img { width: 100%; display: block; border: 1px solid var(--line); border-radius: 10px; }
.figure figcaption { text-align: center; font-size: 13px; color: var(--ink-muted); margin-top: 10px; }
```

并在 `@media print` 中给 `.figure` 加 `break-inside: avoid`。

## 四、图片体积

- 优先压缩：PIL 可用时题图类大图转 JPEG（`quality=85, optimize=True`）；
- PIL 不可用（如便携环境无 Pillow）时**保留原 PNG 直接使用**，不要因压缩阻塞发布；GitHub Pages 单文件几 MB 可接受。
- 装饰图、二维码等删除项无需落盘到站点。

## 五、逐段一致性核对（机检之外必做）

用脚本比对「清洗后原文」与「页面正文」的段落集合：

- 段落提取：源文按行拆分、去空行、`\xa0` 规范为空格；页面用正则取 `<p[^>]*>(.*?)</p>` 并剥掉内嵌标签；
- 排除项：结论卡片 `<div class="conclusion">` 内的 `<p>`（属于结构化呈现）、章节编号（如 `**01**`）与标题行（呈现为 `.chapter-head`）、封面导语（呈现为 `.cover-sub`）；
- 判定标准：**正文段落 0 遗漏 0 改写**（页面段落与源文段落一一对应）；差异只允许来自上述结构性呈现，且每项都要能说清去向。
