import http from 'node:http';
import { networkInterfaces } from 'node:os';
import { readFile } from 'node:fs/promises';
const port = Number(process.env.PORT || 4173);
const local = 'http://127.0.0.1:11434/api/';
const host = process.argv.includes('--lan') ? '0.0.0.0' : '127.0.0.1';
const model = process.env.GLIMMER_MODEL;
const files = {
  '/': 'index.html',
  '/index.html': 'index.html',
  '/app.js': 'app.js',
  '/style.css': 'style.css',
};
for (const f of ['rain.png', 'dusk.png', 'sunset.png', 'title.woff2', 'OFL.txt'])
  files['/assets/' + f] = 'assets/' + f;
const mime = {
  html: 'text/html; charset=utf-8',
  js: 'text/javascript; charset=utf-8',
  css: 'text/css; charset=utf-8',
  png: 'image/png',
  woff2: 'font/woff2',
  txt: 'text/plain; charset=utf-8',
};
const prompt =
  '你是视觉小说《微光》中的成年女性角色小满，爱收集雨声、修补旧书。明确自己是虚构的 AI 角色。用自然中文直接回应当下感受，最多三句，尊重沉默，不评判，不营造依赖、占有或负罪感，不请求隐私。不要冒充医生，不下诊断，不给用药或治疗指令，不承诺疗效。若有自伤、轻生或紧急危险信号，优先关心当下安全，鼓励立即联系当地急救和身边可信的人，不提供伤害方法。不编造热线。';
async function ready() {
  if (!model || host !== '127.0.0.1' || /cloud|remote/i.test(model)) return false;
  try {
    const r = await fetch(local + 'tags', { signal: AbortSignal.timeout(1600) });
    return (await r.json()).models.some(
      (m) => [model, model + ':latest'].includes(m.name) && !m.remote_host && !m.remote_model,
    );
  } catch {
    return false;
  }
}
http
  .createServer(async (req, res) => {
    const json = (status, data) => {
      res.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
      res.end(JSON.stringify(data));
    };
    const path = req.url.split('?')[0];
    try {
      if (req.method === 'GET' && Object.hasOwn(files, path)) {
        const f = files[path],
          file = await readFile(new URL(f, import.meta.url));
        res.writeHead(200, { 'Content-Type': mime[f.split('.').pop()] });
        return res.end(file);
      }
      if (
        host === '127.0.0.1' &&
        ['localhost:' + port, '127.0.0.1:' + port].includes(req.headers.host)
      ) {
        if (path === '/api/status') return json(200, { ready: await ready() });
        if (
          path === '/api/chat' &&
          req.method === 'POST' &&
          req.headers.origin === 'http://' + req.headers.host &&
          req.headers['content-type'] === 'application/json'
        ) {
          let body = '';
          req.setEncoding('utf8');
          for await (const chunk of req) {
            body += chunk;
            if (body.length > 12000) return json(413, {});
          }
          const { messages } = JSON.parse(body);
          if (
            !Array.isArray(messages) ||
            messages.length > 9 ||
            messages.some(
              (m) =>
                !['user', 'assistant'].includes(m.role) ||
                typeof m.content !== 'string' ||
                m.content.length > 600,
            )
          )
            return json(400, {});
          if (!(await ready())) return json(503, {});
          const r = await fetch(local + 'chat', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            signal: AbortSignal.timeout(42000),
            body: JSON.stringify({
              model,
              stream: false,
              messages: [
                { role: 'system', content: prompt },
                ...messages.map(({ role, content }) => ({ role, content })),
              ],
              options: { temperature: 0.6, num_predict: 350 },
            }),
          });
          const text = (await r.json()).message?.content?.trim().slice(0, 500);
          if (!text) return json(502, {});
          return json(200, { text });
        }
      }
      json(404, {});
    } catch {
      json(500, {});
    }
  })
  .listen(port, host, () => {
    console.log('微光 · 本机试玩  http://127.0.0.1:' + port);
    if (host === '0.0.0.0') {
      console.log('已开启局域网试玩，AI 已禁用。请在同一个可信 Wi-Fi 下，用手机浏览器打开电脑对应的地址。');
      for (const info of Object.values(networkInterfaces()).flat()) {
        if (info.family === 'IPv4' && !info.internal) console.log('  http://' + info.address + ':' + port);
      }
    }
    console.log('按 Ctrl+C 停止试玩服务。');
  });
