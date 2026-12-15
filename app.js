'use strict';
const $ = (s) => document.querySelector(s);
const page = $('#page'),
  panel = $('#panel'),
  canvas = $('#motes'),
  ctx = canvas.getContext('2d');
const paths = {
  home: 'M2 11L12 3l10 8m-17-2v12h5v-7h4v7h5V9',
  star: 'M12 1Q13 11 23 12Q13 13 12 23Q11 13 1 12Q11 11 12 1Z',
  spark: 'M10 4Q11 13 19 14Q11 15 10 23Q9 15 1 14Q9 13 10 4Z M19 1v7M15.5 4.5h7',
  music:
    'M9 18V5l11-2v13M9 9l11-2M9 18a3.5 2.6 0 1 1-7 0 3.5 2.6 0 1 1 7 0M20 16a3.5 2.6 0 1 1-7 0 3.5 2.6 0 1 1 7 0',
  mute: 'M9 18V5l11-2v9M9 9l11-2M9 18a3.5 2.6 0 1 1-7 0 3.5 2.6 0 1 1 7 0 M15 15l7 7m0-7-7 7',
  settings:
    'M9.5 3l.7-1h3.6l.7 2.5 2 .9 2.4-1.1 2.4 2.8-1.3 2.1.6 1.9 2.1 1v3.2l-2.7.6-1.2 2 .6 2-3.1 2-1.9-1.9-2.4.3-1.5 2.1-3.4-1.2v-2.8l-1.6-1.5-2.6.1-1.1-3.6 2.2-1.6.3-2.1L2.8 8l2-3.2 2.4.7 1.9-1Z M15.7 12a3.7 3.7 0 1 1-7.4 0 3.7 3.7 0 1 1 7.4 0',
  full: 'M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6',
  close: 'M5 5l14 14M19 5 5 19',
  next: 'M9 5l7 7-7 7',
  down: 'M5 9l7 6 7-6',
  back: 'M20 12H4m7-7-7 7 7 7',
  book: 'M12 6Q7 3 2 5v15q5-2 10 1 5-3 10-1V5q-5-2-10 1v15',
  heart: 'M12 21S2 15 2 8.5C2 2 9 1 12 6c3-5 10-4 10 2.5C22 15 12 21 12 21Z',
  chat: 'M5 18a9 9 0 1 1 4 2l-6 1Z M8 11h.2m3.8 0h.2m3.8 0h.2',
  send: 'M3 10L21 3l-7 18-3-8Z M11 13 21 3',
  moon: 'M21 14A9.5 9.5 0 0 1 10 3a9.5 9.5 0 1 0 11 11Z',
  sun: 'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2',
  rain: 'M5 15a4 4 0 0 1 0-8 6.5 6.5 0 0 1 13 1 4 4 0 0 1 1 8M10 14l-2 5m7-4-2 6',
};

const icon = (name) =>
  '<svg aria-hidden="true" viewBox="0 0 24 24"><path d="' + paths[name] + '"/></svg>';
const btn = (act, txt, cls = 'row', ico = '', attrs = '') =>
  `<button class="${cls}" data-act="${act}" ${attrs}>${ico ? icon(ico) : ''}${txt}</button>`;
const round = (act, ico, label) =>
  btn(act, '', 'circle', ico, 'aria-label="' + label + '" title="' + label + '"');
const row = (act, txt, ico, tag = '') =>
  btn(act, txt + (tag ? '<span>' + tag + '</span>' : ''), 'row', ico);
function day(d = new Date()) {
  return [d.getFullYear(), d.getMonth() + 1, d.getDate()]
    .map((n) => String(n).padStart(2, '0'))
    .join('-');
}
const key = 'glimmer.demo.v1';
const initial = () => ({
  done: false,
  step: 0,
  choice: 0,
  mirror: 0,
  visits: [],
  moods: {},
  gifts: {},
  check: '',
  sky: 'sunset',
  still: matchMedia('(prefers-reduced-motion: reduce)').matches,
});
let state = initial(),
  temporary = false;
try {
  Object.assign(state, JSON.parse(localStorage.getItem(key)));
} catch {
  temporary = true;
}
function save() {
  try {
    localStorage.setItem(key, JSON.stringify(state));
  } catch {
    temporary = true;
  }
}
let toastTimer;
function toast(msg) {
  const n = $('#notice');
  n.textContent = msg;
  n.classList.add('on');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => n.classList.remove('on'), 3200);
}
function modal(title, html) {
  panel.innerHTML =
    '<div class="panelhead"><h2 id="panelTitle">' +
    title +
    '</h2>' +
    round('close', 'close', '关闭') +
    '</div><div class="content stack">' +
    html +
    '</div>';
  if (!panel.open) panel.showModal();
  panel.scrollTop = 0;
}
function closePanel() {
  panel.close();
  panel.innerHTML = '';
}
panel.addEventListener('click', (e) => {
  if (e.target === panel) {
    const r = panel.getBoundingClientRect();
    if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom)
      closePanel();
  }
});
const actions = {
  close: closePanel,
  full: async () => {
    try {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await document.documentElement.requestFullscreen();
    } catch {
      toast('当前浏览器不支持全屏');
    }
  },
};
document.addEventListener('click', (e) => {
  const b = e.target.closest('[data-act]');
  if (!b || b.disabled) return;
  const [act, arg] = b.dataset.act.split(':');
  actions[act]?.(arg);
});
let scene = 'rain',
  screen = 'title',
  audioCtx,
  sound = false,
  master,
  melody,
  frame = 0;
function tools() {
  $('#tools').innerHTML =
    round('audio', sound ? 'music' : 'mute', sound ? '关闭音乐' : '开启音乐') +
    (document.fullscreenEnabled ? round('full', 'full', '切换全屏') : '') +
    round('settings', 'settings', '设置');
  $('#tools .circle').classList.toggle('active', sound);
}
function tone(hz, len = 3, gain = 0.052, delay = 0) {
  if (!sound) return;
  const a = audioCtx,
    o = a.createOscillator(),
    v = a.createGain(),
    t = a.currentTime + delay;
  o.type = 'sine';
  o.frequency.value = hz;
  v.gain.setValueAtTime(0.0001, t);
  v.gain.exponentialRampToValueAtTime(gain, t + 0.06);
  v.gain.exponentialRampToValueAtTime(0.0001, t + len);
  o.connect(v);
  v.connect(master);
  o.start(t);
  o.stop(t + len + 0.05);
}
function chime() {
  [523.25, 659.25, 784, 1046.5].forEach((n, i) => tone(n, 2, 0.04, i * 0.14));
}
actions.audio = async () => {
  if (!window.AudioContext && !window.webkitAudioContext) return toast('当前浏览器不支持音乐');
  if (!audioCtx) {
    audioCtx = new (window.AudioContext || window.webkitAudioContext)();
    master = audioCtx.createGain();
    master.connect(audioCtx.destination);
  }
  sound = !sound;
  tools();
  clearInterval(melody);
  if (!sound) {
    await audioCtx.suspend();
    return;
  }
  await audioCtx.resume();
  let i = 0;
  const play = () => {
    const n = [659, 587, 494, 0, 440, 392, 494, 0, 523, 659, 784, 0, 740, 587, 494, 0][i % 16];
    if (n) tone(n, 3.6, 0.037);
    if (i % 4 === 0) {
      const b = [164.81, 146.83, 130.81, 146.83][(i / 4) % 4];
      tone(b, 5, 0.04);
      tone(b * 1.5, 4, 0.028, 0.4);
    }
    i++;
  };
  play();
  melody = setInterval(play, 970);
};
const motes = Array.from({ length: 65 }, () => [
  Math.random(),
  Math.random(),
  Math.random(),
  Math.random() * 6.28,
]);
function renderAir(t = 0) {
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  for (const [x, y, k, p] of motes) {
    const px = x * canvas.width + Math.sin(p + t * 0.0004) * 14,
      py = ((y + 1 - ((t * (0.000013 + k * 0.000021)) % 1)) % 1) * canvas.height;
    const r = 0.7 + k * 1.65;
    ctx.globalAlpha = 0.47 + 0.42 * Math.sin(t * 0.0014 + p);
    ctx.fillStyle = '#fff3bf';
    ctx.shadowColor = '#ffa931';
    ctx.shadowBlur = r * 4;
    ctx.beginPath();
    ctx.arc(px, py, r, 0, Math.PI * 2);
    ctx.fill();
  }
  if (!state.still) frame = requestAnimationFrame(renderAir);
}
function layout() {
  const w = innerWidth,
    h = innerHeight,
    ratio = 1672 / 941,
    iw = Math.max(w, h * ratio),
    ih = iw / ratio;
  canvas.width = w;
  canvas.height = h;
  const x = (w - iw) * 0.64 + iw * 0.64,
    y = (h - ih) * 0.47 + ih * 0.535;
  for (const el of [$('#halo'), $('.touch')].filter(Boolean)) {
    el.style.left = x + 'px';
    el.style.top = y + 'px';
  }
  $('#halo').hidden = scene === 'dusk';
  cancelAnimationFrame(frame);
  renderAir();
}
window.addEventListener('resize', layout);
function display(view, art, markup) {
  screen = view;
  scene = art;
  document.body.className =
    (view === 'title' ? 'title' : 'playing') + (state.still ? ' still' : ' animate');
  document.querySelectorAll('#world img').forEach((img) => img.classList.toggle('show', img.id === art));
  $('#back').innerHTML =
    view === 'title'
      ? ''
      : round('home', 'home', '回到标题') +
        (view === 'story'
          ? '<span class="glass">序章 · 听雨的人</span>'
          : btn('journal', '心情手记', 'glass', 'book'));
  page.innerHTML = markup;
  layout();
}
const logo = `<div class="brand"><svg class="orbit" viewBox="0 0 440 225" aria-hidden="true">
<path d="M48 155Q-10 106 148 48M268 23Q379 8 394 45Q419 96 297 156M255 172Q110 225 50 188" opacity=".7"/>
<path d="M12 184Q84 203 218 153Q324 113 416 26" opacity=".54"/>
<g fill="currentColor"><path d="M357 0Q359 26 378 30Q359 32 357 62Q354 32 336 30Q354 26 357 0M59 35Q60 50 73 52Q60 54 59 70Q57 54 45 52Q57 50 59 35M276 142Q277 157 291 159Q277 161 276 178Q274 161 262 159Q274 157 276 142"/>
<circle cx="93" cy="76" r="3"/><circle cx="48" cy="188" r="3"/><circle cx="393" cy="85" r="2"/><circle cx="220" cy="184" r="2"/></g></svg><h1>微光</h1></div><div class="english">GLIMMER</div>`;
function home() {
  closePanel();
  display(
    'title',
    'rain',
    `<section class="splash"><div class="arrive">${logo}
 <p class="tagline">「 在雨停之前，陪我坐一会儿吧。 」</p>
 ${btn('start', (state.done ? '回到窗边' : state.step ? '继续故事' : '开始故事') + icon('next'), 'start primary', 'spark')}</div></section>
 <footer>${btn('profile', '小满档案', 'link', 'star')}<i></i>${btn('journal', '心情手记', 'link', 'book')}</footer>`,
  );
}
actions.home = home;
actions.profile = () =>
  modal(
    '小满的档案',
    `<img class="portrait" src="${$('#dusk').src}" alt="雨窗前的小满">
<h3>小满　<small>22 岁 · 雨声收藏家</small></h3>
<p>住在旧书店楼上的阁楼，平时替人修补旧书。爱吃烤得有点焦的吐司，讨厌茶包的线掉进杯子里。</p>
<p>她给每场雨起名字，把写着名字的纸条折成星星。最近，窗台上攒了好几张空白的纸。</p>
${row('start', state.done ? '去窗边坐坐' : '去见小满', 'spark')}
${state.done ? row('replay', '重温序章', 'book', '保留收藏') : ''}`,
  );

const answers = ['今天先不写了吧。', '空着的这一页也很好。', '（在她身旁坐下）'];
const rainNames = ['漏拍的圆舞曲', '小猫下楼梯', '一场没有名字的雨'];
const replies = [
  '那我把笔盖盖上了。咔哒。原来这个声音也挺好听的。',
  '嗯。留白的地方，正好能看见纸上的小纤维。像很细的云。',
  '她把毛毯往你这边拉了一点。好一阵子，你们都没说话。',
];
const mirrors = [
  '你刚刚说，「今天先不写了吧。」那你今天没做完的事，也可以先放一放吗？',
  '你说，空着的这一页也很好。你的今天，就算有一大片空白，也可以很好。',
  '刚才我一句话也说不出来。你还是坐下了。现在，换我陪你坐一会儿。',
];
// Each branch carries an earlier gesture into the reflection.
function storyLines() {
  const i = state.choice,
    j = state.mirror;
  return [
    ['阁楼', '你推开旧书店阁楼的门。雨落在斜斜的玻璃窗上。窗边坐着一个人，膝上摊着一本厚厚的手记。'],
    ['窗边的女孩', '呀，楼下那扇门又忘记锁了。……进来吧。左边那块地板会响，踩右边。'],
    ['小满', '我叫小满。那边那杯茶是刚泡的。你要是也走累了，就在这儿躲一会儿雨吧。'],
    ['雨声手记', '纸页上贴着一颗颗拆开的纸星星。第一颗上写着「煮沸的汽水」，第二颗叫「一千颗跳跳糖」。'],
    ['小满', '每下一场雨，我就给它起个名字。写在纸条上，再折成星星。等到冬天，就能拆开听夏天了。'],
    ['小满', '可最近，连提笔都好费劲。明明是我最喜欢做的事……这一页，我已经翻来翻去好几天了。', answers],
    [i === 2 ? '窗边' : '小满', replies[i]],
    ['窗边', '一滴雨从玻璃上滑下来，碰到窗框。嗒、嗒嗒……停了好一会儿，又是轻轻的一声。'],
    [
      '小满',
      '听见了吗？最后那一滴，像是跑错了门，绕了一大圈才找过来。你觉得这场雨叫什么好？',
      rainNames,
    ],
    [
      '小满',
      j === 2
        ? '那就让它没有名字。我也有点喜欢这样。'
        : '「' + rainNames[j] + '」……念一遍，真的能听见呢。',
    ],
    ['窗边', '小满沿着旧折痕，把那张空白纸条折了起来。最后一个角鼓起来的时候，里面好像有一点亮。'],
    ['小满', '咦，靠近你，它好像就暖一点。要一起碰一碰这颗星星吗？', 'light'],
    ['小满', '……啊。原来雨停了。你看，连对面钟楼上的金鱼风向标都看得见了。'],
    ['窗边', '小满把小圆镜转向你。镜子里，你下意识地摸了摸头发。镜中的小满，也碰了碰她的星星发夹。'],
    ['小满', '有没有一种可能，我就是那个……你累得说不出话时，躲到这里来的你？'],
    ['小满', mirrors[i]],
    ['小满', '这颗星星一人一半吧。我的那一半别在头发上。你的……就放在口袋里，哪天摸到了，就会想起今天。'],
    [
      '雨声手记',
      '你在第一页看见一行自己的字。\n「' + rainNames[j] + '。今天，有人陪我听到了最后一滴。」',
      'finish',
    ],
  ];
}
let replay = false;
function checkin() {
  const date = day();
  if (state.visits.includes(date)) return false;
  state.visits.push(date);
  save();
  return true;
}
actions.start = () => {
  closePanel();
  replay = false;
  if (state.done) {
    room();
    if (state.moods[day()] === undefined && lastAsked !== day()) {
      lastAsked = day();
      actions.mood();
    }
  } else story();
};
actions.replay = () => {
  closePanel();
  replay = true;
  state.step = 0;
  story();
};
function story() {
  const n = state.step,
    [name, line, choices] = storyLines()[n];
  const lighting = choices === 'light',
    end = choices === 'finish';
  const opts = Array.isArray(choices)
    ? '<div class="choices">' +
      choices.map((txt, k) => btn('choose:' + k, txt, 'option')).join('') +
      '</div>'
    : '';
  const words =
    '<span class="speaker">' +
    icon('star') +
    name +
    '</span><span class="words">' +
    line.replace('\n', '<br>') +
    '</span>';
  const box = Array.isArray(choices)
    ? '<div class="textbox">' + words + '</div>'
    : btn(
        'advance',
        words +
          '<span class="tip">' +
          (lighting ? '轻触星星 ✧' : end ? '收下星星 ✧' : icon('down')) +
          '</span>',
        'textbox',
      );
  display(
    'story',
    n < 11 ? 'dusk' : n === 11 ? 'rain' : 'sunset',
    (lighting ? btn('advance', '', 'touch', '', 'aria-label="点亮星星"') : '') +
      '<section class="story" aria-live="polite"><div class="arrive">' +
      opts +
      box +
      '</div></section>',
  );
  if (n > 0) $('#back').insertAdjacentHTML('beforeend', round('prev', 'back', '上一句'));
  if (n === 12) chime();
}
actions.prev = () => {
  if (state.step > 0) {
    state.step--;
    save();
    story();
  }
};
actions.choose = (k) => {
  state[state.step === 5 ? 'choice' : 'mirror'] = Number(k);
  advance();
};
function advance() {
  if (state.step === storyLines().length - 1) {
    if (!state.done) state.rain = state.mirror;
    state.done = true;
    state.step = 0;
    state.sky = 'sunset';
    save();
    room();
    if (!replay && state.moods[day()] === undefined) {
      lastAsked = day();
      actions.mood();
    }
    replay = false;
    return;
  }
  state.step++;
  save();
  story();
}
actions.advance = advance;
document.addEventListener('keydown', (e) => {
  if (panel.open || screen !== 'story' || e.repeat) return;
  if (e.key === 'ArrowLeft') actions.prev();
  if (
    e.key === 'ArrowRight' ||
    (document.activeElement === document.body && ['Enter', ' '].includes(e.key))
  ) {
    e.preventDefault();
    $('.textbox[data-act]')?.click();
  }
});
let lastAsked = '',
  seconds = 0,
  reminded = false;
setInterval(() => {
  if (document.hidden || screen !== 'room') return;
  if (++seconds >= 1200 && !reminded && !panel.open) {
    reminded = true;
    modal(
      '窗边的钟响了',
      `<p>已经一起坐了二十分钟。要不要起身喝口水？今天的星星已经收好了。</p>${btn('home', '今天到这里', 'primary')}${btn('close', '再坐一会儿', 'link')}`,
    );
  }
}, 1000);
const greetings = [
  '你的那半颗星星，还在口袋里吗？今天想和我做点什么？',
  '我把两张椅子都搬到了窗边。这样我们就不用挤在一张上了。',
  '刚才楼下的猫踩了装订线，拖着半本书跑了。还好我追得快。',
  '茶有点烫。趁它晾着，我们看看今天的云吧。',
  '今天书店里收来一本旧地图，里面夹着一片银杏叶。',
  '你来得正好。我在给雨声手记做封面，想挑个好听的名字。',
  '今早风很大。星星滚了满地，我干脆把它们排成了星座。',
];
function room() {
  closePanel();
  const first = checkin(),
    count = state.visits.length;
  const line =
    state.gifts[day()] !== undefined ? giftReplies[state.gifts[day()]] : greetings[(count - 1) % 7];
  display(
    'room',
    state.sky,
    `<section class="room arrive"><div class="speaker">${icon('spark')}小满</div><p>${line}</p>
 <div class="actions">${btn('chat', '和小满聊天', 'primary', 'chat')}${btn('collect', '收集雨声', 'glass', 'rain')}${btn('stars', '星星手札', 'glass', 'star')}</div></section>`,
  );
  if (first) toast('今日星星已收好　✦　' + count + ' 天');
}
const giftNames = [
  '沸腾的茶壶',
  '阁楼的脚步',
  '窗边的风铃',
  '午后的猫爪',
  '黄昏的钟摆',
  '海边的信',
  '星星落进杯子',
];
const giftReplies = [
  '咕嘟，咕嘟……好像茶壶在跟窗户聊天。明天我想试试把茶叶换成橘子皮。',
  '以前我总绕着会响的地板走。现在，倒想踩上去和雨合个拍。',
  '你听，风铃没响的时候，也能听见雨声的尾巴。谢谢你陪我听完。',
  '那只猫把脚印也盖进了书里。我想把这一页留作扉页。',
  '我给那座钟画了两根分针，一根给你，一根给我。我们可以走得不一样快。',
  '那张写着海的纸，我折成了小船。这里的雨，说不定也去过海边。',
  '我把这一周的声音都装订好了。封面上，有我们两个人的名字。',
];
let picked = [];
actions.collect = () => {
  checkin();
  if (state.gifts[day()] !== undefined) return giftDone();
  picked = [];
  const points = [
    [14, 56],
    [35, 26],
    [52, 67],
    [70, 40],
    [86, 18],
  ];
  modal(
    '收集雨声',
    `<div class="sub">随意点亮三颗星，给小满留下一段雨声。没有时间限制。</div>
 <div class="skybox">${points.map(([x, y], i) => btn('note:' + i, '', 'note', 'star', 'aria-label="雨滴 ' + (i + 1) + '" style="left:' + x + '%;top:' + y + '%"')).join('')}</div>
 <div id="beat" class="gold">哪一颗先落下？</div><button class="glass" data-act="previewRain">试听雨声</button>
 ${btn('quiet', '直接折好今天的星星', 'row', 'rain')}`,
  );
};
actions.note = (n) => {
  if (picked.includes(n) || picked.length >= 3) return;
  picked.push(n);
  const el = $('[data-act="note:' + n + '"]');
  el.classList.add('lit');
  el.disabled = true;
  tone([392, 440, 523, 587, 659][n]);
  $('#beat').textContent = '✦ '.repeat(picked.length) + '· '.repeat(3 - picked.length);
  if (picked.length === 3) $('#beat').innerHTML = btn('fold', '把雨声折成星星', 'primary', 'spark');
};
actions.quiet = () => {
  picked = ['0', '1', '2'];
  actions.fold();
};
actions.fold = () => {
  const used = Object.values(state.gifts),
    cycle = used.slice(Math.floor(used.length / 7) * 7);
  let idx = (Number(picked.join('')) + used.length) % 7;
  for (let i = 0; i < 7 && cycle.includes(idx); i++) idx = (idx + 1) % 7;
  state.gifts[day()] = idx;
  save();
  room();
  chime();
  giftDone();
};
function giftDone() {
  const i = state.gifts[day()];
  modal(
    '今日的纸星星',
    '<h3>✦　' +
      giftNames[i] +
      '</h3><p>' +
      giftReplies[i] +
      '</p><small>今天的声音已经收藏。下次来，还能收集新的雨声。</small>' +
      row('stars', '翻开星星手札', 'book') +
      btn('close', '回到窗边', 'primary'),
  );
}
actions.sky = (art) => {
  state.sky = art;
  save();
  room();
};
actions.stars = () => {
  const days = state.visits.length,
    gifts = Object.entries(state.gifts).reverse();
  modal(
    '星星手札',
    `<h3>一起度过了 ${days} 天</h3>
 <div class="constellation">${Array.from({ length: 7 }, (_, i) => '<span class="' + (i < ((days - 1) % 7) + 1 ? 'lit' : '') + '">' + icon('star') + '</span>').join('')}</div>
 <small>每次到访，每天留一颗星。每七颗连成一座星桥，隔多久都算数。已完成 ${Math.floor(days / 7)} 座。</small>
 <h3>窗外的光</h3><div class="chips">${[
   ['sunset', '晚霞'],
   ['rain', '微雨'],
   ['dusk', '暮蓝'],
 ]
   .map(([id, name]) => btn('sky:' + id, (id === state.sky ? '✓ ' : '') + name, 'glass'))
   .join('')}</div>
 <hr><h3>小满的雨声集 · ${new Set(Object.values(state.gifts)).size} / 7</h3>
 <p class="sub">序章　${rainNames[state.rain || 0]}<br>每收集一种声音，小满就为新书写下一页。</p>
 ${gifts.length ? gifts.map(([date, i]) => '<details><summary>' + giftNames[i] + '　<small>' + date + '</small></summary><p>' + giftReplies[i] + '</p></details>').join('') : row('collect', '一起写下第一页', 'spark')}
 ${new Set(Object.values(state.gifts)).size === 7 ? '<h3>新书完成 · 两个人的雨季</h3><p>扉页上，小满画了一扇窗，窗边有两只杯子。她把笔递给你。这次，空白的地方留给我们一起画。</p>' : ''}
 ${row('replay', '重温序章', 'book', '保留收藏')}`,
  );
};

const moods = ['很沉重', '有点累', '说不清', '还算平静', '有点开心'];
const moodReplies = [
  '今天这段路好像很长。你可以在这儿歇一歇，不用整理好心情再来。',
  '我把最软的靠垫留给你了。茶还热着。',
  '那就先让它没有名字。跟没写字的那颗星星一样。',
  '我把窗户开了一条缝。风吹进来，刚刚好。',
  '我想把这一刻夹在手记里。以后翻到这一页，就能再见到它。',
];
const support =
  '<p>如果你可能马上伤害自己、已经受伤或服用了过量药物，请立即联系当地急救服务或前往最近的急诊。尽量去有人陪伴的安全地方，远离可能伤害自己的物品。</p><p>可以对信任的人说「我现在很难熬，能来陪我，或和我一起去寻求帮助吗？」</p><p class="sub">也可以联系当地心理援助热线、医生或心理健康专业人员。游戏无法监护你的安全或代为呼救。</p>';
actions.help = () => modal('需要现实中的支持', support + btn('close', '我知道了', 'primary'));
actions.settings = () =>
  modal(
    '设置',
    `
 ${row('motion', '动态光效', 'spark', state.still ? '已关闭' : '已开启')}
 ${row('music', '背景音乐', 'music', sound ? '已开启' : '已关闭')}
 ${row('help', '寻求支持', 'heart')}
 ${row('profile', '小满档案', 'book')}
 <hr><h3>微光　<small>体验版 0.1</small></h3><div class="sub">情绪陪伴游戏，无法诊断或治疗疾病。每天的心情、到访日期、筛查完成日期和游戏进度${temporary ? '暂时仅保留在当前页面。' : '保存在当前浏览器，使用这台设备的人可能看到。'}不保存量表答案、分数或聊天正文。<br>音乐为原创合成旋律，标题字使用马善政字体。</div>
 ${btn('confirmClear', '清除本机记录', 'link')}`,
  );
actions.motion = () => {
  state.still = !state.still;
  save();
  document.body.classList.toggle('still', state.still);
  document.body.classList.toggle('animate', !state.still);
  layout();
  actions.settings();
};
actions.music = async () => {
  await actions.audio();
  actions.settings();
};
actions.confirmClear = () =>
  modal(
    '清除本机记录？',
    '<p>这将移除本浏览器中《微光》的全部进度、收藏、心情和设置，无法撤销。</p>' +
      btn('close', '保留记录', 'primary') +
      btn('clear', '确认清除', 'row'),
  );
actions.clear = () => {
  try {
    localStorage.removeItem(key);
  } catch {}
  location.reload();
};
actions.mood = () =>
  modal(
    '此刻的你，感觉如何？',
    `
 <small>可以每天记一次，也可以随时改写。只记在本机。</small>
 <div class="stack">${moods.map((m, i) => btn('moodSet:' + i, m, 'row' + (state.moods[day()] === i ? ' selected' : ''), ['rain', 'moon', 'star', 'spark', 'sun'][i])).join('')}</div>
 ${btn('close', '今天先不说', 'link')}`,
  );
actions.moodSet = (i) => {
  state.moods[day()] = Number(i);
  save();
  modal(
    '小满',
    '<p>' +
      moodReplies[i] +
      '</p>' +
      btn('close', screen === 'room' ? '坐一会儿' : '收好手记', 'primary') +
      (i === '0' ? row('help', '寻求支持', 'heart') : ''),
  );
};
function ready() {
  return !state.check || (Date.parse(day()) - Date.parse(state.check)) / 86400000 >= 7;
}
actions.journal = () => {
  const entries = Object.entries(state.moods).sort().reverse().slice(0, 7);
  modal(
    '心情手记',
    `
 ${row('mood', '今天的心情', 'heart', moods[state.moods[day()]] || '记一笔')}
 ${entries.length ? '<small>最近的记录 · 仅在本机</small>' + entries.map(([date, i]) => '<div class="entry">' + date + '<span>' + moods[i] + '</span>' + btn('erase:' + date, '', 'link', 'close', 'aria-label="删除 ' + date + ' 的心情"') + '</div>').join('') : ''}
 <hr><h3>每周自愿筛查</h3>
 <div class="sub">PHQ-2 两项抑郁筛查，回顾过去两周。每隔七天可以做一次，前后两次涵盖的日期有重叠。跳过不影响故事和奖励。</div>
 ${ready() ? row('test', '查看两道题', 'book', '自愿参加') : '<p>上次完成于 ' + state.check + '，满七天后可以再次填写。</p>'}
 ${row('help', '寻求支持', 'heart')}
 <small>本游戏用于陪伴和记录感受，不能代替诊断或治疗。</small>`,
  );
};
actions.erase = (d) => {
  delete state.moods[d];
  save();
  actions.journal();
};
actions.test = () => {
  if (!ready()) return actions.journal();
  const fields = ['做事时提不起劲或没有兴趣', '感到心情低落、沮丧或绝望']
    .map(
      (q, i) =>
        `<fieldset><legend>${i + 1}. ${q}</legend>${['没有', '有几天', '一半以上的时间', '几乎每天'].map((a, n) => `<label><input required type="radio" name="q${i}" value="${n}"> ${a}</label>`).join('')}</fieldset>`,
    )
    .join('');
  modal(
    'PHQ-2 · 自愿筛查',
    `<p>近 2 周内，您以下症状出现的频率如何？</p>
 <form class="stack" id="testForm">${fields}<small>仅用于初步筛查，不能诊断。结果只显示一次，仅在本机记录完成日期。随时可以退出。</small><button class="primary">查看结果</button></form>${btn('close', '先不填写', 'link')}`,
  );
  $('#testForm').onsubmit = (e) => {
    e.preventDefault();
    const data = new FormData(e.target),
      score = Number(data.get('q0')) + Number(data.get('q1'));
    state.check = day();
    save();
    modal(
      '本次筛查',
      `<h3>PHQ-2　${score} / 6</h3><p>${score >= 3 ? '达到常用的进一步评估参考值（3 分）。建议联系医生或心理健康专业人员，做更完整的评估。' : '低于常用的进一步评估参考值（3 分）。这不能排除抑郁。如果困扰持续或影响生活，也值得向专业人员求助。'}</p>
  <p class="sub">分数不能用于诊断，也不能评估你是否安全。如果此刻可能伤害自己，请立即联系当地急救服务并请信任的人陪伴。</p>
  ${row('help', '寻求支持', 'heart')}${btn('close', '关闭并丢弃分数', 'primary')}`,
    );
  };
};
const safety =
  /自杀|轻生|自残|伤害自己|结束生命|了结自己|割腕|跳楼|跳河|寻死|吞药|死了算|想死|想要死|想去死|不想活|不想再活|活不下去|没法活|不想醒|想消失|永远睡|活着没|去死|suicid|killmyself|wanttodie|selfharm|endmylife/i;
const chatPresets = [
  [
    /没用|做不好|失败|差劲|自责|糟糕|讨厌自己|不够好|废物/,
    [
      '听起来，你对自己说了很重的话。如果是我遇到同样的事，你会怎么跟我说呢？',
      '你可以暂时不评价今天的自己。愿意把最难的那一刻单独说给我听吗？',
    ],
  ],
  [
    /累|不想动|没劲|没力气|疲|好困|什么都不想/,
    [
      '连说话都费力的时候，发一个句号就好。我把茶放在你手边。',
      '要把刚才那张毯子拉过来吗？我们可以什么也不安排。',
    ],
  ],
  [/失眠|睡不|噩梦/, ['夜里醒着，时间好像过得特别慢。想跟我说说脑子里一直转的那件事吗？']],
  [
    /焦虑|慌|担心|紧张|害怕|压力/,
    [
      '我们先把明天的事放一会儿。要不要找一找，身边有什么东西是蓝色的？',
      '听起来有些事让你很不安。你可以慢慢说，也可以停在这里。',
    ],
  ],
  [/没人|孤单|孤独|寂寞|想家/, ['一个人扛着很久了吧。有没有一个人，你希望现在可以给他发条消息？']],
  [
    /不开心|不快乐|难过|低落|伤心|想哭|抑郁|难受/,
    ['如果你想哭，旁边有纸巾。今天不需要勉强自己笑。', '你希望有人听你说说，还是想先安静地坐一会儿？'],
  ],
  [/安静|不想说|听雨|^。$/, ['好。我们就听一会儿雨。', '……嗒。嗒嗒。远处传来一声很轻的车铃。']],
  [/开心|快乐|高兴|好事/, ['这件开心的事，你最想记住的是哪个瞬间？']],
  [/你好|小满|在吗/, ['我在折新的一颗纸星星呢。要不要挑一张喜欢的颜色？']],
  [
    /吃药|停药|诊断|剂量/,
    ['用药和诊断的事，请和医生商量。你愿意的话，我们可以先想想最希望问医生什么。'],
  ],
];
let chat = [],
  online = false,
  available = false,
  pending = false,
  seq = 0;
function canned(text) {
  const pool = chatPresets.find(([re]) => re.test(text))?.[1] || [
    '我还不太懂那种感受。你愿意再说一点吗？',
    '先停一下也可以。你希望我听你说，还是陪你听雨？',
    '如果把这一刻写进手记里，你会给它起什么名字？',
  ];
  return pool[
    chat.filter((m) => m.role === 'assistant' && pool.includes(m.content)).length % pool.length
  ];
}
function renderLog() {
  const log = $('#log');
  if (!log) return;
  log.replaceChildren();
  for (const m of chat) {
    const el = document.createElement('div');
    el.className = 'bubble' + (m.role === 'user' ? ' you' : '');
    el.textContent = m.content;
    log.append(el);
  }
  log.scrollTop = log.scrollHeight;
  $('#chatbox button').disabled = pending;
  $('#msg').placeholder = pending ? '小满正在回信…' : '写给小满…';
}
actions.chat = () => {
  if (!chat.length) chat.push({ role: 'assistant', content: '窗边还有位置。今天，你想从哪一句开始？' });
  modal(
    '和小满聊天',
    `<div class="sub">${online ? '本地 AI 对话 · 回复可能有误' : '离线预写对白 · 根据关键词回应'}。仅限陪伴，无法提供医疗建议。关闭对话即清空。</div>
 <div id="log" aria-live="polite"></div>
 <div class="chips">${['今天好累', '我很难过', '想听雨'].map((t, i) => btn('say:' + i, t, 'glass')).join('')}</div>
 <form class="line" id="chatbox"><input type="text" id="msg" maxlength="500" autocomplete="off" aria-label="写给小满"><button class="circle" aria-label="发送">${icon('send')}</button></form>
 <div class="entry"><button class="link sub" data-act="ai">${online ? '切换到预写对白' : '本地 AI 选项'}</button><button class="link sub" data-act="help">寻求支持</button></div>`,
  );
  $('#chatbox').onsubmit = (e) => {
    e.preventDefault();
    say($('#msg').value.trim());
  };
  renderLog();
};
function resetChat() {
  chat = [];
  online = false;
  pending = false;
  seq++;
}
panel.addEventListener('close', () => {
  if (!panel.open) {
    resetChat();
    panel.replaceChildren();
  }
});
actions.say = (i) => say(['今天好累', '我很难过', '想听雨'][i]);
actions.ai = async () => {
  if (pending) return;
  if (online) {
    resetChat();
    return actions.chat();
  }
  try {
    available =
      location.protocol !== 'file:' &&
      (await (await fetch('/api/status', { signal: AbortSignal.timeout(2500) })).json()).ready;
  } catch {
    available = false;
  }
  if (!$('#log')) return;
  modal(
    '本地 AI 选项',
    `<p>${available ? '本机模型已连接。开启后，新消息和最近几轮对话会发给本机运行的模型。切换模式会清空当前对话。请勿输入隐私信息。' : '当前没有连接本机模型。离线版使用预写对白。运行随附的本地服务并连接 Ollama 模型后，可在这里开启 AI 对话。'}</p>
 <small>AI 可能误解你的话，无法作出诊断或处理紧急情况。每日心情和量表不会发送给模型。</small>${available ? btn('enable', '清空并开启本地 AI', 'primary') : ''}${btn('chat', '返回对话', 'link')}`,
  );
};
actions.enable = () => {
  if (available) {
    resetChat();
    online = true;
    actions.chat();
  }
};
async function say(text) {
  if (pending || !text) return;
  $('#msg').value = '';
  if (safety.test(text.replace(/[\s，。！…,.！？?]/g, ''))) {
    resetChat();
    return modal(
      '先照顾此刻的安全',
      '<p>谢谢你说出来。你现在安全吗？</p>' + support + btn('close', '回到窗边', 'primary'),
    );
  }
  chat.push({ role: 'user', content: text });
  pending = true;
  renderLog();
  const curr = ++seq;
  let answer;
  try {
    if (online) {
      const res = await fetch('/api/chat', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ messages: chat.slice(-9) }),
        signal: AbortSignal.timeout(45000),
      });
      if (!res.ok) throw Error();
      answer = (await res.json()).text;
      if (!answer) throw Error();
    } else {
      await new Promise((r) => setTimeout(r, 350));
      answer = canned(text);
    }
  } catch {
    answer = '本机模型暂时没有回应。你可以稍后再试，或切换到预写对白。';
  }
  if (curr !== seq) return;
  chat.push({ role: 'assistant', content: answer });
  pending = false;
  renderLog();
}

let rainSound;
actions.previewRain = async () => {
  if (rainSound) {
    rainSound.close();
    rainSound = null;
    const button = $('[data-act=previewRain]');
    if (button) button.textContent = '试听雨声';
    return;
  }
  const Audio = window.AudioContext || window.webkitAudioContext;
  if (!Audio) return;
  const c = (rainSound = new Audio());
  const button = $('[data-act=previewRain]');
  button.textContent = '停止试听';
  const dur = 8,
    buf = c.createBuffer(1, c.sampleRate * dur, c.sampleRate),
    data = buf.getChannelData(0);
  let last = 0;
  for (let i = 0; i < data.length; i++) {
    last = 0.95 * last + 0.05 * (Math.random() * 2 - 1);
    data[i] = last + 0.045 * (Math.random() * 2 - 1);
  }
  const src = c.createBufferSource(),
    v = c.createGain();
  src.buffer = buf;
  src.connect(v);
  v.connect(c.destination);
  v.gain.setValueAtTime(0, 0);
  v.gain.linearRampToValueAtTime(0.44, 1);
  v.gain.setValueAtTime(0.44, 6.5);
  v.gain.linearRampToValueAtTime(0, dur);
  for (let i = 0; i < 70; i++) {
    const osc = c.createOscillator(),
      amp = c.createGain(),
      t = Math.random() * 7 + 0.2,
      f = 560 + Math.random() * 1300;
    osc.frequency.setValueAtTime(f, t);
    osc.frequency.linearRampToValueAtTime(f * 1.4, t + 0.024);
    amp.gain.setValueAtTime(0.0001, t);
    amp.gain.linearRampToValueAtTime(0.012, t + 0.003);
    amp.gain.exponentialRampToValueAtTime(0.0001, t + 0.08);
    osc.connect(amp);
    amp.connect(v);
    osc.start(t);
    osc.stop(t + 0.09);
  }
  src.onended = () => {
    if (c === rainSound) actions.previewRain();
  };
  src.start();
};
panel.addEventListener('close', () => {
  if (rainSound) actions.previewRain();
});
tools();
home();
