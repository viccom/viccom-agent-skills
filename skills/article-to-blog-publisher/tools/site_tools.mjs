#!/usr/bin/env node
/**
 * site_tools.mjs — 静态博客站点辅助工具（零依赖，Node >= 18）
 * 站点本身保持纯静态零程序；本脚本仅用于 Agent 的自检与发布副本准备。
 *
 * 用法:
 *   node site_tools.mjs check <site_dir>
 *       自检：1) 本地 href/src 断链  2) site-manifest.json 与文章页/索引一致性
 *            3) 首页 LIMIT 与 manifest.homeLimit 一致  4) 分类计数一致
 *   node site_tools.mjs publish-copy <site_dir> <out_dir> <sharecode>
 *       生成发布副本：复制站点（排除 .git 与 out_dir 自身），为所有本地 href/src
 *       追加 ?sharecode=<sharecode>（已含 sharecode 的跳过）。仅 HTML 被改写。
 */
import fs from 'node:fs';
import path from 'node:path';

const [cmd, ...args] = process.argv.slice(2);

const LOCAL_RE = /^(?!https?:|#|mailto:|data:|\?)([^"']+)$/;

function walk(dir, exts, out = []) {
  for (const name of fs.readdirSync(dir)) {
    if (name === '.git' || name.startsWith('.wbapp')) continue;
    const p = path.join(dir, name);
    const st = fs.statSync(p);
    if (st.isDirectory()) walk(p, exts, out);
    else if (exts.some(e => name.endsWith(e))) out.push(p);
  }
  return out;
}

function checkLocalRefs(file, siteDir, errors) {
  const html = fs.readFileSync(file, 'utf8');
  const re = /(href|src)="([^"]+)"/g;
  let m;
  while ((m = re.exec(html))) {
    const v = m[2].split('?')[0].split('#')[0];
    if (!v || !LOCAL_RE.test(m[2]) || !LOCAL_RE.test(v)) continue;
    if (/^(https?:|#|mailto:|data:|\?)/.test(m[2])) continue;
    const target = path.resolve(path.dirname(file), v);
    if (!fs.existsSync(target)) {
      errors.push(`断链: ${path.relative(siteDir, file)} -> ${m[2]}`);
    }
  }
}

function check(siteDir) {
  const errors = [], warnings = [];
  const htmlFiles = walk(siteDir, ['.html']);
  for (const f of htmlFiles) checkLocalRefs(f, siteDir, errors);

  const mfPath = path.join(siteDir, 'site-manifest.json');
  if (!fs.existsSync(mfPath)) {
    warnings.push('缺少 site-manifest.json（建议补齐，作为站点现状事实源）');
  } else {
    const mf = JSON.parse(fs.readFileSync(mfPath, 'utf8'));
    // 文章页存在性 + manifest 顺序（按日期倒序）
    const posts = mf.posts || [];
    const sorted = [...posts].sort((a, b) => b.date.localeCompare(a.date));
    posts.forEach((p, i) => {
      if (!fs.existsSync(path.join(siteDir, 'posts', p.slug, 'index.html')))
        errors.push(`manifest 文章页缺失: posts/${p.slug}/index.html`);
      if (p.slug !== sorted[i]?.slug)
        errors.push(`manifest posts 未按日期倒序: 第 ${i + 1} 位应为 ${sorted[i]?.slug}，实际 ${p.slug}`);
    });
    // 首页 LIMIT 与 homeLimit
    const indexHtml = fs.readFileSync(path.join(siteDir, 'index.html'), 'utf8');
    const limit = indexHtml.match(/var\s+LIMIT\s*=\s*(\d+)/);
    if (!limit) errors.push('index.html 未找到 var LIMIT = N');
    else if (mf.site?.homeLimit != null && Number(limit[1]) !== mf.site.homeLimit)
      errors.push(`index.html LIMIT=${limit[1]} 与 manifest.homeLimit=${mf.site.homeLimit} 不一致`);
    // 首页应展示前 homeLimit 篇（按日期倒序）
    const showN = mf.site?.homeLimit ?? posts.length;
    sorted.slice(0, showN).forEach(p => {
      if (!indexHtml.includes(`posts/${p.slug}/index.html`))
        errors.push(`首页应展示但缺少文章: ${p.slug}`);
    });
    sorted.slice(showN).forEach(p => {
      if (indexHtml.includes(`posts/${p.slug}/index.html`))
        errors.push(`超出 homeLimit=${showN} 但首页仍展示: ${p.slug}`);
    });
    // 分类页计数
    const catHtml = fs.readFileSync(path.join(siteDir, 'categories.html'), 'utf8');
    for (const c of mf.categories || []) {
      const rows = (catHtml.match(new RegExp(`data-group="${c.key}"[\\s\\S]*?(?=<div class="list-group|<button class="more-btn)`)) || [''])[0]
        .match(/archive-row/g);
      const n = rows ? rows.length : 0;
      if (n !== c.count) errors.push(`分类 ${c.key}(${c.name}) 行数 ${n} 与 manifest.count=${c.count} 不一致`);
      if (!catHtml.includes(`data-key="${c.key}"`)) errors.push(`分类 ${c.key} 缺少筛选按钮`);
    }
    // 每篇文章都在分类页出现
    for (const p of posts) {
      if (!catHtml.includes(`posts/${p.slug}/index.html`))
        errors.push(`categories.html 缺少文章: ${p.slug}`);
    }
  }

  console.log(`检查文件数: ${htmlFiles.length}`);
  warnings.forEach(w => console.log('  [警告] ' + w));
  if (errors.length) {
    errors.forEach(e => console.log('  [错误] ' + e));
    console.log(`结果: ${errors.length} 个错误，${warnings.length} 个警告`);
    process.exit(1);
  }
  console.log(`结果: 通过（${warnings.length} 个警告）`);
}

function publishCopy(siteDir, outDir, sharecode) {
  if (path.resolve(outDir).startsWith(path.resolve(siteDir) + path.sep))
    throw new Error('out_dir 不能位于 site_dir 内部');
  fs.rmSync(outDir, { recursive: true, force: true });
  fs.cpSync(siteDir, outDir, { recursive: true, filter: s => !s.endsWith(`${path.sep}.git`) && !path.basename(s).startsWith('.wbapp') });
  let n = 0;
  for (const f of walk(outDir, ['.html'])) {
    let html = fs.readFileSync(f, 'utf8');
    html = html.replace(/(href|src)="([^"]+)"/g, (all, attr, v) => {
      if (/^(https?:|#|mailto:|data:|\?)/.test(v) || v.includes('sharecode=')) return all;
      n++;
      return `${attr}="${v}?sharecode=${sharecode}"`;
    });
    fs.writeFileSync(f, html);
  }
  console.log(`发布副本已生成: ${outDir}（追加 sharecode 的本地链接 ${n} 处）`);
}

if (cmd === 'check' && args[0]) check(path.resolve(args[0]));
else if (cmd === 'publish-copy' && args[0] && args[1] && args[2])
  publishCopy(path.resolve(args[0]), path.resolve(args[1]), args[2]);
else {
  console.log('用法:\n  node site_tools.mjs check <site_dir>\n  node site_tools.mjs publish-copy <site_dir> <out_dir> <sharecode>');
  process.exit(2);
}
