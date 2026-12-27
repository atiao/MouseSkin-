#!/usr/bin/env node
// MouseSkin 素材工作台 · 本地服务（零依赖，Node 18+）
// 用法：node tools/workbench/server.mjs [--port 8787] [--no-open]
// 职责：托管可视化界面 + 接收上传的图片/声音素材 → 写入 packs/<slug>/ → 调用引擎 --pack-check 校验 → 提供 zip 下载

import http from 'node:http';
import fs from 'node:fs';
import fsp from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync, spawn } from 'node:child_process';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..', '..');
const PUBLIC = path.join(__dirname, 'public');
const PACKS = path.join(ROOT, 'packs');
const APP_BIN = path.join(ROOT, 'build', 'MeowCursor');
const APP_BUNDLE = path.join(ROOT, 'build', 'MeowCursor.app');
const APP_BUNDLE_BIN = path.join(APP_BUNDLE, 'Contents', 'MacOS', 'MeowCursor');

// 「套到鼠标」：由本服务直接 spawn `build/MeowCursor --theme <素材包>`（独立会话、不经过 open / LaunchServices，
// 避免 ~/Desktop 的 TCC 隐私限制导致素材包读取失败回退成内置矢量猫），并把当前生效的素材包记录到
// 构建目录状态文件（build/ 不入库）。
const SKIN_STATE_FILE = path.join(ROOT, 'build', '.meow-skin-state.json');

const args = process.argv.slice(2);
const portArg = args.indexOf('--port');
const PORT = portArg >= 0 ? Number(args[portArg + 1]) : Number(process.env.PORT || 8787);
const NO_OPEN = args.includes('--no-open');

const ANIM_KEYS = ['idle', 'walk', 'run', 'click', 'roll', 'nap', 'drag'];
const SOUND_KEYS = ['click', 'roll'];
const MIME = {
  '.html': 'text/html; charset=utf-8', '.css': 'text/css; charset=utf-8', '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8', '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg',
  '.webp': 'image/webp', '.gif': 'image/gif', '.svg': 'image/svg+xml', '.ico': 'image/x-icon',
  '.wav': 'audio/wav', '.mp3': 'audio/mpeg', '.aiff': 'audio/aiff', '.aif': 'audio/aiff', '.m4a': 'audio/mp4',
  '.ogg': 'audio/ogg', '.wasm': 'application/wasm', '.txt': 'text/plain; charset=utf-8', '.pdf': 'application/pdf',
};

function json(res, code, obj) {
  if (!res || res.headersSent || res.writableEnded || res.destroyed) return;
  try {
    const body = JSON.stringify(obj);
    res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Content-Length': Buffer.byteLength(body), 'Cache-Control': 'no-store' });
    res.end(body);
  } catch { /* 客户端已断开或响应已发出，忽略 */ }
}

function runMatteBin(args) {
  return new Promise((resolve, reject) => {
    const child = spawn(APP_BIN, args, { stdio: ['ignore', 'pipe', 'pipe'] });
    let stdout = '', stderr = '';
    const timer = setTimeout(() => {
      try { child.kill('SIGKILL'); } catch {}
      reject(new Error('人像 AI 抠图超时（120s）'));
    }, 120000);
    child.stdout.on('data', d => { stdout += d.toString(); });
    child.stderr.on('data', d => { stderr += d.toString(); });
    child.on('error', err => { clearTimeout(timer); reject(err); });
    child.on('close', code => { clearTimeout(timer); resolve({ status: code, stdout, stderr }); });
  });
}

function safeSlug(s) {
  return typeof s === 'string' && /^[a-z0-9][a-z0-9-_]{1,40}$/.test(s);
}

function readBody(req, limit = 160 * 1024 * 1024) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (c) => {
      size += c.length;
      if (size > limit) { reject(new Error('请求体过大（上限 160MB）')); req.destroy(); return; }
      chunks.push(c);
    });
    req.on('end', () => resolve(Buffer.concat(chunks)));
    req.on('error', reject);
  });
}

function decodeDataURL(dataURL) {
  const m = /^data:([^;,]+);base64,(.+)$/s.exec(dataURL || '');
  if (!m) throw new Error('素材数据格式不是 base64 dataURL');
  return { mime: m[1], buf: Buffer.from(m[2], 'base64') };
}

function runPackCheck(dir) {
  if (!fs.existsSync(APP_BIN)) return { ran: false, ok: false, output: '尚未构建引擎（先运行 ./build.sh），已跳过自动校验；素材包仍已写入磁盘。' };
  const r = spawnSync(APP_BIN, ['--pack-check', dir], { encoding: 'utf8', timeout: 20000 });
  return { ran: true, ok: r.status === 0, output: `${r.stdout || ''}${r.stderr || ''}`.trim() };
}

// MARK: - 鼠标皮肤「套到鼠标 / 退出」（open 独立实例 + 构建目录状态文件）

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function runCmd(cmd, args, timeout = 8000) {
  try {
    const r = spawnSync(cmd, args, { encoding: 'utf8', timeout });
    return { code: r.status == null ? -1 : r.status, out: `${r.stdout || ''}${r.stderr || ''}`.trim() };
  } catch (e) {
    return { code: -1, out: e.message };
  }
}

// 只匹配引擎进程本身（-x 精确进程名），不会误伤工作台或其它 node 进程
function meowPids() {
  const r = runCmd('/usr/bin/pgrep', ['-x', 'MeowCursor'], 3000);
  return (r.out || '').split(/\s+/).filter((s) => /^\d+$/.test(s)).map(Number);
}

async function readSkinState() {
  try {
    const st = JSON.parse(await fsp.readFile(SKIN_STATE_FILE, 'utf8'));
    return st && typeof st === 'object' ? st : null;
  } catch { return null; }
}

async function writeSkinState(st) {
  try {
    await fsp.mkdir(path.dirname(SKIN_STATE_FILE), { recursive: true });
    await fsp.writeFile(SKIN_STATE_FILE, JSON.stringify(st, null, 2) + '\n', 'utf8');
  } catch (e) { console.warn(`[workbench] 写入皮肤状态失败（已忽略）：${e.message}`); }
}

async function clearSkinState() {
  try { await fsp.rm(SKIN_STATE_FILE, { force: true }); } catch (e) { console.warn(`[workbench] 清理皮肤状态失败（已忽略）：${e.message}`); }
}

async function skinStatus() {
  const pids = meowPids();
  const st = await readSkinState();
  let slug = null;
  let name = null;
  if (pids.length && st && st.slug) {
    // 只有在记录的进程仍然存活时才认为该素材包正在使用（兼容手动 open 启动的未知实例：仅显示运行中）
    if (!st.pid || pids.includes(Number(st.pid))) { slug = st.slug; name = st.name || null; }
  }
  return { ok: true, running: pids.length > 0, pids, slug, name, state: st };
}

async function waitPidsCleared(ms) {
  const deadline = Date.now() + ms;
  while (Date.now() < deadline) {
    if (!meowPids().length) return true;
    await sleep(120);
  }
  return !meowPids().length;
}

async function stopSkinProcess() {
  // 引擎收到 SIGTERM / SIGINT 会配平恢复系统指针后退出（见 Sources/main.swift installSignalHandlers）
  if (!meowPids().length) return true;
  runCmd('/usr/bin/pkill', ['-TERM', '-x', 'MeowCursor'], 5000);
  if (await waitPidsCleared(1800)) return true;
  runCmd('/usr/bin/pkill', ['-INT', '-x', 'MeowCursor'], 5000);
  return await waitPidsCleared(1800);
}

async function handleApply(req, res) {
  let payload = {};
  try { payload = JSON.parse((await readBody(req, 1024 * 1024)).toString('utf8') || '{}'); }
  catch { payload = {}; }
  const slug = String(payload.slug || '').trim();
  if (!safeSlug(slug)) return json(res, 400, { ok: false, error: '素材包标识不合法' });
  const dir = path.join(PACKS, slug);
  let manifest;
  try { manifest = JSON.parse(await fsp.readFile(path.join(dir, 'manifest.json'), 'utf8')); }
  catch { return json(res, 404, { ok: false, error: `素材包 ${slug} 不存在，请先生成素材包` }); }
  const bin = fs.existsSync(APP_BIN) ? APP_BIN : (fs.existsSync(APP_BUNDLE_BIN) ? APP_BUNDLE_BIN : null);
  if (!bin) return json(res, 503, { ok: false, error: '引擎尚未构建（先运行 ./build.sh），无法套用到鼠标' });
  const sound = payload.sound === true && Object.keys(manifest.sounds || {}).length > 0;
  const name = manifest.name || slug;

  try {
    if (!(await stopSkinProcess())) {
      return json(res, 500, { ok: false, error: '旧指针进程未能退出，请稍后重试' });
    }
    const before = new Set(meowPids());
    const extraArgs = ['--theme', dir];
    if (sound) extraArgs.push('--sound');
    // 直接 spawn 引擎二进制，绝不经过 `open` / LaunchServices：
    // 仓库若在 ~/Desktop 下，LaunchServices 启动的 App 会被 macOS「桌面文件夹」隐私保护拦截，
    // 读不到 packs/ 的素材包 → 主题加载失败静默回退成内置矢量猫（看起来就是「变成猫猫指针」）；
    // 由本进程直接 spawn 的子进程继承当前终端的文件访问权限，素材包能正常加载。
    // detached：独立会话/进程组，stdio 全部忽略，不随工作台服务退出而结束。
    const child = spawn(bin, extraArgs, { cwd: ROOT, detached: true, stdio: 'ignore', env: process.env });
    child.unref();
    let pids = [];
    for (let i = 0; i < 30; i++) {
      await sleep(150);
      pids = meowPids().filter((p) => !before.has(p));
      if (pids.length) break;
    }
    if (!pids.length) {
      return json(res, 500, { ok: false, error: '喵喵指针未能启动（请确认引擎已构建且素材包通过校验）', ...(await skinStatus()) });
    }
    await writeSkinState({ slug, name, sound, pid: pids[0], at: new Date().toISOString() });
    const st = await skinStatus();
    return json(res, 200, {
      ...st, ok: true, slug, name, sound,
      message: `已套到鼠标：${name}（进程 ${pids.join(' / ')}，关闭工作台后依然生效）`,
    });
  } catch (e) {
    return json(res, 500, { ok: false, error: `套用失败：${e.message}` });
  }
}

async function handleStop(req, res) {
  try {
    const cleared = await stopSkinProcess();
    await clearSkinState();
    const st = await skinStatus();
    return json(res, 200, {
      ...st,
      ok: cleared,
      message: cleared ? '已退出喵喵指针，系统鼠标指针已恢复' : '退出超时，请从菜单栏 🐱 → 退出喵喵指针',
      error: cleared ? undefined : '喵喵指针未能在限定时间内退出',
    });
  } catch (e) {
    return json(res, 500, { ok: false, error: `退出失败：${e.message}` });
  }
}

async function handleSave(req, res) {
  let payload;
  try {
    payload = JSON.parse((await readBody(req)).toString('utf8'));
  } catch (e) {
    return json(res, 400, { ok: false, error: `请求解析失败：${e.message}` });
  }
  const slug = String(payload.slug || '').trim();
  if (!safeSlug(slug)) return json(res, 400, { ok: false, error: '素材包标识 slug 需为 2~41 位小写字母/数字/-/_，且以字母或数字开头' });
  if (slug === 'cat-example') return json(res, 400, { ok: false, error: 'cat-example 是内置示例包，请换一个标识（例如 my-cat）' });

  const cw = Number(payload.canvas?.width), ch = Number(payload.canvas?.height);
  if (!(cw >= 32 && cw <= 2048 && ch >= 32 && ch <= 2048)) return json(res, 400, { ok: false, error: '画布宽高需在 32~2048 之间' });

  const animations = payload.animations && typeof payload.animations === 'object' ? payload.animations : {};
  const animsOut = {};
  const files = [];
  let frameTotal = 0;
  let skinType = payload.skinType === 'static' || payload.skinType === 'dynamic' ? payload.skinType : null;
  if (skinType === 'static') {
    // 静态皮肤：只保留首帧（优先 idle 的第一帧，否则取第一个有帧的动画的第一帧）
    let first = null;
    for (const key of ['idle', ...ANIM_KEYS.filter(k => k !== 'idle')]) {
      const a = animations[key];
      if (a && Array.isArray(a.frames) && a.frames.length > 0) { first = a.frames[0]; break; }
    }
    if (first == null) return json(res, 400, { ok: false, error: '至少为一个状态上传图片帧（建议先上传 idle / walk）' });
    let dec;
    try { dec = decodeDataURL(first); } catch (e) { return json(res, 400, { ok: false, error: `idle 第 1 帧：${e.message}` }); }
    if (!/^image\/(png|jpeg|webp)$/.test(dec.mime)) return json(res, 400, { ok: false, error: 'idle 第 1 帧图片类型仅支持 png/jpeg/webp' });
    const ext = dec.mime === 'image/jpeg' ? 'jpg' : dec.mime.split('/')[1];
    const rel = `idle/00.${ext}`;
    files.push({ rel, buf: dec.buf });
    animsOut.idle = { frames: [rel], fps: 1, loop: true };
    frameTotal = 1;
  } else {
    for (const key of ANIM_KEYS) {
      const a = animations[key];
      if (!a || !Array.isArray(a.frames) || a.frames.length === 0) continue;
      if (a.frames.length > 60) return json(res, 400, { ok: false, error: `动画 ${key} 帧数过多（上限 60）` });
      const rels = [];
      for (let i = 0; i < a.frames.length; i++) {
        let dec;
        try { dec = decodeDataURL(a.frames[i]); } catch (e) { return json(res, 400, { ok: false, error: `${key} 第 ${i + 1} 帧：${e.message}` }); }
        if (!/^image\/(png|jpeg|webp)$/.test(dec.mime)) return json(res, 400, { ok: false, error: `${key} 第 ${i + 1} 帧图片类型仅支持 png/jpeg/webp` });
        const ext = dec.mime === 'image/jpeg' ? 'jpg' : dec.mime.split('/')[1];
        const rel = `${key}/${String(i).padStart(2, '0')}.${ext}`;
        files.push({ rel, buf: dec.buf });
        rels.push(rel);
        frameTotal++;
      }
      const fps = Math.min(60, Math.max(0.5, Number(a.fps) || 10));
      animsOut[key] = { frames: rels, fps, loop: a.loop !== false };
    }
    if (frameTotal === 0) return json(res, 400, { ok: false, error: '至少为一个状态上传图片帧（建议先上传 idle / walk）' });
    skinType = frameTotal <= 1 ? 'static' : 'dynamic';
  }

  const soundsOut = {};
  const soundsIn = payload.sounds && typeof payload.sounds === 'object' ? payload.sounds : {};
  const usedNames = new Set();
  for (const key of SOUND_KEYS) {
    const s = soundsIn[key];
    if (!s || !s.dataURL) continue;
    let dec;
    try { dec = decodeDataURL(s.dataURL); } catch (e) { return json(res, 400, { ok: false, error: `声音 ${key}：${e.message}` }); }
    if (!/^audio\//.test(dec.mime)) return json(res, 400, { ok: false, error: `声音 ${key} 不是音频文件` });
    let base = path.basename(String(s.filename || `${key}.wav`)).replace(/[^\w.\-]+/g, '_');
    if (!/\.[a-z0-9]{2,5}$/i.test(base)) {
      const extMap = { 'audio/wav': 'wav', 'audio/x-wav': 'wav', 'audio/wave': 'wav', 'audio/mpeg': 'mp3', 'audio/mp3': 'mp3', 'audio/aiff': 'aiff', 'audio/x-aiff': 'aiff', 'audio/mp4': 'm4a', 'audio/x-m4a': 'm4a', 'audio/ogg': 'ogg', 'audio/flac': 'flac' };
      base += '.' + (extMap[dec.mime] || 'wav');
    }
    let name = base, n = 2;
    while (usedNames.has(name)) { name = base.replace(/(\.[^.]+)$/, `-${n}$1`); n++; }
    usedNames.add(name);
    const rel = `sounds/${name}`;
    files.push({ rel, buf: dec.buf });
    soundsOut[key] = { file: rel, volume: Math.min(1, Math.max(0, Number(s.volume ?? 1))) };
  }

  // 图鉴按状态上传的原始图片：写入 states/<id>/ 并在 manifest 中保留映射
  const atlasStatesOut = {};
  const atlasIn = payload.atlasStates && typeof payload.atlasStates === 'object' ? payload.atlasStates : {};
  for (const [id, st] of Object.entries(atlasIn)) {
    if (!/^[a-z0-9][a-z0-9-]{1,40}$/.test(id)) continue;
    if (!st || !Array.isArray(st.frames) || st.frames.length === 0 || st.frames.length > 60) continue;
    const rels = [];
    for (let i = 0; i < st.frames.length; i++) {
      let dec;
      try { dec = decodeDataURL(st.frames[i]); } catch (e) { return json(res, 400, { ok: false, error: `图鉴状态 ${id} 第 ${i + 1} 帧：${e.message}` }); }
      if (!/^image\/(png|jpeg|webp)$/.test(dec.mime)) return json(res, 400, { ok: false, error: `图鉴状态 ${id} 仅支持 png/jpeg/webp` });
      const ext = dec.mime === 'image/jpeg' ? 'jpg' : dec.mime.split('/')[1];
      const rel = `states/${id}/${String(i).padStart(2, '0')}.${ext}`;
      files.push({ rel, buf: dec.buf });
      rels.push(rel);
    }
    const animKey = ANIM_KEYS.includes(st.animKey) ? st.animKey : 'idle';
    atlasStatesOut[id] = {
      name: String(st.name || id).slice(0, 60),
      animKey,
      skinType: st.skinType === 'static' ? 'static' : 'dynamic',
      frames: rels,
    };
  }

  // 写入磁盘（先写临时目录再替换，避免半成品）
  await fsp.mkdir(PACKS, { recursive: true });
  const target = path.join(PACKS, slug);
  const tmp = path.join(PACKS, `.tmp-${slug}-${Date.now()}`);
  try {
    for (const f of files) {
      const fp = path.join(tmp, f.rel);
      await fsp.mkdir(path.dirname(fp), { recursive: true });
      await fsp.writeFile(fp, f.buf);
    }
    const manifest = {
      name: String(payload.name || slug).slice(0, 60),
      version: 1,
      skinType,
      canvas: { width: cw, height: ch },
      hotspot: {
        x: Math.min(cw, Math.max(0, Number(payload.hotspot?.x ?? cw / 2))),
        y: Math.min(ch, Math.max(0, Number(payload.hotspot?.y ?? ch * 0.86))),
      },
      scale: Math.min(4, Math.max(0.2, Number(payload.scale ?? 1))),
      mirror: payload.mirror !== false,
      particles: payload.particles === true,
      follow: { x: Number(payload.follow?.x ?? 0) || 0, y: Number(payload.follow?.y ?? 0) || 0 },
      animations: animsOut,
      sounds: soundsOut,
      atlasStates: atlasStatesOut,
    };
    await fsp.writeFile(path.join(tmp, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n', 'utf8');
    // 替换旧素材包：先把旧目录改名为隐藏临时名再清理（清理失败不影响新包），随后把新目录原子改名到位
    if (fs.existsSync(target)) {
      const old = path.join(PACKS, `.old-${slug}-${Date.now()}`);
      try {
        await fsp.rename(target, old);
        await cleanupTmp(old);
      } catch (e) {
        await cleanupTmp(tmp);
        return json(res, 500, { ok: false, error: `替换旧素材包失败：${e.message}` });
      }
    }
    await fsp.rename(tmp, target);
  } catch (e) {
    await cleanupTmp(tmp);
    return json(res, 500, { ok: false, error: `写入素材包失败：${e.message}` });
  }

  const check = runPackCheck(target);
  const rel = path.relative(ROOT, target);
  json(res, 200, {
    ok: true, slug, dir: target, relDir: rel, frames: frameTotal, skinType, animations: Object.keys(animsOut), sounds: Object.keys(soundsOut), atlasStates: Object.keys(atlasStatesOut),
    check, zipUrl: `/api/zip/${slug}`,
    // `open` 启动的 App 工作目录是 `/`，因此 --theme 必须给绝对路径
    launchCommand: `open "${APP_BUNDLE}" --args --theme "${target}"`,
    launchCommandWithSound: Object.keys(soundsOut).length ? `open "${APP_BUNDLE}" --args --theme "${target}" --sound` : '',
    message: `${skinType === 'static' ? '静态皮肤' : '动态皮肤'}素材包已生成：${rel}（${frameTotal} 帧${Object.keys(soundsOut).length ? ' + ' + Object.keys(soundsOut).length + ' 个声音' : ''}）`,
  });
}

async function handleMatte(req, res) {
  let payload;
  try {
    payload = JSON.parse((await readBody(req)).toString('utf8'));
  } catch (e) {
    return json(res, 400, { ok: false, error: `请求解析失败：${e.message}` });
  }
  const images = Array.isArray(payload.images) ? payload.images : [];
  if (images.length === 0 || images.length > 60) {
    return json(res, 400, { ok: false, error: '一次最多处理 60 帧图片' });
  }
  if (!fs.existsSync(APP_BIN)) {
    return json(res, 503, { ok: false, error: '引擎未构建，无法使用人像 AI 抠图；先运行 ./build.sh' });
  }
  const feather = Math.min(5, Math.max(0, Number(payload.feather ?? 1.5)));
  const tmp = path.join(ROOT, 'build', `.matte-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`);
  try {
    await fsp.mkdir(tmp, { recursive: true });
    for (let i = 0; i < images.length; i++) {
      let dec;
      try { dec = decodeDataURL(images[i]); }
      catch (e) { return json(res, 400, { ok: false, error: `第 ${i + 1} 帧：${e.message}` }); }
      if (!/^image\/(png|jpeg|webp)$/.test(dec.mime)) {
        return json(res, 400, { ok: false, error: `第 ${i + 1} 帧仅支持 png/jpeg/webp` });
      }
      await fsp.writeFile(path.join(tmp, `frame_${String(i).padStart(3, '0')}.png`), dec.buf);
    }
    const r = await runMatteBin(['--matte-dir', tmp, '--feather', String(feather)]);
    let report = {};
    try {
      const line = (r.stdout || '').split('\n').find(l => l.trim().startsWith('{'));
      if (line) report = JSON.parse(line);
    } catch { /* ignore */ }
    const out = [];
    for (let i = 0; i < images.length; i++) {
      const buf = await fsp.readFile(path.join(tmp, `frame_${String(i).padStart(3, '0')}.png`));
      out.push(`data:image/png;base64,${buf.toString('base64')}`);
    }
    const skippedIndices = (Array.isArray(report.skippedFiles) ? report.skippedFiles : [])
      .map(n => /^frame_(\d+)\.png$/.exec(n)?.[1])
      .filter(v => v !== undefined)
      .map(v => Number(v))
      .filter(i => i >= 0 && i < images.length);
    json(res, 200, {
      ok: r.status === 0,
      mode: 'vision',
      images: out,
      count: report.count || 0,
      skipped: report.skipped || 0,
      skippedIndices,
      errors: report.errors || [],
      output: `${r.stdout || ''}${r.stderr || ''}`.trim(),
    });
  } catch (e) {
    json(res, 500, { ok: false, error: `人像 AI 抠图失败：${e.message}` });
  } finally {
    await cleanupTmp(tmp);
  }
}

// 清理临时产物：删除失败仅告警，绝不让清理异常拖垮服务进程（如外部 safe-delete 守卫拦截）
async function cleanupTmp(p) {
  try { await fsp.rm(p, { recursive: true, force: true }); }
  catch (e) { console.warn(`[workbench] 清理临时路径失败（已忽略）：${p} · ${e.message}`); }
}

async function handleZip(res, slug) {
  if (!safeSlug(slug)) return json(res, 400, { ok: false, error: 'bad slug' });
  const dir = path.join(PACKS, slug);
  if (!fs.existsSync(path.join(dir, 'manifest.json'))) return json(res, 404, { ok: false, error: '素材包不存在' });
  // 直接用系统 zip 输出到 stdout，不在磁盘生成临时 zip，避免删除临时文件（也避免阻塞事件循环）
  const buf = await new Promise((resolve, reject) => {
    const p = spawn('/usr/bin/zip', ['-r', '-q', '-', slug], { cwd: PACKS, stdio: ['ignore', 'pipe', 'pipe'] });
    const chunks = [];
    let err = '';
    p.stdout.on('data', c => chunks.push(c));
    p.stderr.on('data', c => { err += c.toString(); });
    p.on('error', reject);
    p.on('close', code => code === 0 ? resolve(Buffer.concat(chunks)) : reject(new Error(err.trim() || `zip 退出码 ${code}`)));
  }).catch(e => { json(res, 500, { ok: false, error: '打包失败：' + e.message }); return null; });
  if (!buf) return;
  if (!buf.length) return json(res, 500, { ok: false, error: '打包失败：zip 输出为空' });
  res.writeHead(200, {
    'Content-Type': 'application/zip',
    'Content-Length': buf.length,
    'Content-Disposition': `attachment; filename="${slug}.meowpack.zip"`,
    'Cache-Control': 'no-store',
  });
  res.end(buf);
}

async function listPacks() {
  try {
    const ents = await fsp.readdir(PACKS, { withFileTypes: true });
    const out = [];
    for (const e of ents) {
      if (!e.isDirectory() || e.name.startsWith('.')) continue;
      let name = e.name, frames = 0, animations = 0, hasSound = false, manifestSkinType = null;
      try {
        const m = JSON.parse(await fsp.readFile(path.join(PACKS, e.name, 'manifest.json'), 'utf8'));
        name = m.name || e.name;
        const animMap = m.animations || {};
        animations = Object.keys(animMap).length;
        frames = Object.values(animMap).reduce((n, a) => n + (a.frames?.length || 0), 0);
        hasSound = Object.keys(m.sounds || {}).length > 0;
        manifestSkinType = m.skinType || null;
      } catch { /* 非素材包目录，忽略 */ }
      const type = manifestSkinType === 'static' || (manifestSkinType !== 'dynamic' && frames <= 1 && animations <= 1) ? 'static' : 'dynamic';
      out.push({ slug: e.name, name, frames, type, animations, hasSound });
    }
    return out.sort((a, b) => a.slug.localeCompare(b.slug));
  } catch { return []; }
}

async function serveFile(res, filePath) {
  try {
    const st = await fsp.stat(filePath);
    if (!st.isFile()) throw new Error('not file');
    const ext = path.extname(filePath).toLowerCase();
    res.writeHead(200, { 'Content-Type': MIME[ext] || 'application/octet-stream', 'Content-Length': st.size, 'Cache-Control': 'no-store' });
    const stream = fs.createReadStream(filePath);
    stream.on('error', () => { if (!res.headersSent) { res.writeHead(404); res.end('Not Found'); } else { res.destroy(); } });
    stream.pipe(res);
  } catch {
    if (!res.headersSent && !res.writableEnded) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      res.end('Not Found');
    }
  }
}

const server = http.createServer(async (req, res) => {
  res.on('error', () => { /* 客户端中断连接，不影响服务进程 */ });
  try {
    const url = new URL(req.url, `http://${req.headers.host || '127.0.0.1'}`);
    let pathname = decodeURIComponent(url.pathname);

    if (req.method === 'GET' && pathname === '/api/info') {
      return json(res, 200, { ok: true, appBuilt: fs.existsSync(APP_BIN), matteVision: fs.existsSync(APP_BIN), appBundle: APP_BUNDLE, root: ROOT, packs: await listPacks(), port: PORT, skin: await skinStatus() });
    }
    if (req.method === 'GET' && pathname === '/api/packs') {
      return json(res, 200, { ok: true, packs: await listPacks() });
    }
    if (req.method === 'GET' && pathname === '/api/skin') {
      return json(res, 200, await skinStatus());
    }
    if (req.method === 'POST' && pathname === '/api/apply') {
      return await handleApply(req, res);
    }
    if (req.method === 'POST' && pathname === '/api/stop') {
      return await handleStop(req, res);
    }
    if (req.method === 'POST' && pathname === '/api/save') {
      return await handleSave(req, res);
    }
    if (req.method === 'POST' && pathname === '/api/matte') {
      return await handleMatte(req, res);
    }
    if (req.method === 'GET' && pathname.startsWith('/api/zip/')) {
      return await handleZip(res, pathname.slice('/api/zip/'.length));
    }
    if (req.method === 'GET' && pathname === '/') {
      pathname = '/index.html';
    }
    if (req.method === 'GET' && pathname.startsWith('/repo/')) {
      const rel = pathname.slice('/repo/'.length);
      const fp = path.resolve(ROOT, rel);
      if (!fp.startsWith(ROOT + path.sep)) { res.writeHead(403); return res.end('Forbidden'); }
      return await serveFile(res, fp);
    }
    if (req.method === 'GET') {
      const fp = path.resolve(PUBLIC, '.' + pathname);
      if (!fp.startsWith(PUBLIC + path.sep)) { res.writeHead(403); return res.end('Forbidden'); }
      return await serveFile(res, fp);
    }
    json(res, 404, { ok: false, error: 'not found' });
  } catch (e) {
    json(res, 500, { ok: false, error: e.message });
  }
});

server.on('clientError', (e, socket) => {
  if (socket.writable) socket.end('HTTP/1.1 400 Bad Request\r\n\r\n');
});

server.on('error', (e) => {
  if (e.code === 'EADDRINUSE') {
    console.error(`端口 ${PORT} 已被占用，请换一个：node tools/workbench/server.mjs --port ${PORT + 1}`);
  } else {
    console.error('服务启动失败：', e.message);
  }
  process.exit(1);
});

server.listen(PORT, '127.0.0.1', () => {
  const url = `http://127.0.0.1:${PORT}/`;
  console.log(`\n🐱 MouseSkin 素材工作台已启动：${url}`);
  console.log(`   仓库：${ROOT}`);
  console.log(`   引擎：${fs.existsSync(APP_BIN) ? '已构建（生成素材包后会自动 --pack-check 校验）' : '未构建（可先运行 ./build.sh）'}`);
  console.log('   按 Ctrl+C 结束服务\n');
  if (!NO_OPEN) {
    try { spawn('open', [url], { stdio: 'ignore', detached: true }).unref(); } catch { /* ignore */ }
  }
});
