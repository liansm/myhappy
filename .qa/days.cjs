const { chromium } = require('playwright-core');
const assert = require('node:assert/strict');
const http = require('node:http');
(async () => {
  let calls = 0;
  const mock = http.createServer((req, res) => {
    if (req.url === '/api/tags') return res.end(JSON.stringify({ models: [{ name: 'local-stub' }] }));
    calls++;
    res.end(JSON.stringify({ message: { content: '本地测试成功。' } }));
  });
  await new Promise((ok, no) => mock.once('error', no).listen(11434, '127.0.0.1', ok));
  const b = await chromium.launch({ channel: 'chrome' });
  try {
    process.env.PORT = '4198';
    process.env.GLIMMER_MODEL = 'local-stub';
    await import('../server.mjs');
    const p = await b.newPage({ reducedMotion: 'reduce', timezoneId: 'Asia/Shanghai' });
    p.setDefaultTimeout(2600);
    const errors = [];
    p.on('pageerror', (e) => errors.push(e));
    await p.clock.install({ time: new Date('2026-12-24T04:00:00Z') });
    await p.goto('http://127.0.0.1:4198/');
    const tap = async (a) =>
      p
        .locator('[data-act="' + a + '"]')
        .last()
        .click();
    await p.evaluate(() => {
      state.done = true;
      state.check = day();
      save();
      home();
    });
    for (let d of [24, 25, 29, 30, 31, 32, 35]) {
      await p.clock.setSystemTime(new Date(Date.UTC(2026, 11, d, 4)));
      await tap('start');
      await tap('close');
      await tap('journal');
      assert.equal(await p.locator('[data-act="test"]').count(), Number(d >= 31));
      await tap('close');
      await tap('collect');
      await tap('previewRain');
      await tap('quiet');
      await tap('close');
      await tap('home');
    }
    assert.deepEqual(
      await p.evaluate(() => [state.visits.length, new Set(Object.values(state.gifts)).size]),
      [7, 7],
    );
    await tap('start');
    await tap('stars');
    assert.match(await p.innerText('dialog'), /新书完成/);
    await tap('close');
    await tap('chat');
    await tap('ai');
    await tap('enable');
    await tap('say:0');
    await p.getByText('本地测试成功。').waitFor();
    assert.equal(calls, 1);
    await tap('close');
    await p.clock.runFor(1201000);
    await p.getByText('窗边的钟响了').waitFor();
    assert.deepEqual(errors, []);
    console.log('PASS weekly, rollover, missed days, 7 stories, sound, AI mock and reminder');
  } finally {
    await b.close();
    mock.close();
  }
})().then(
  () => process.exit(0),
  (e) => {
    console.error(e);
    process.exit(1);
  },
);
