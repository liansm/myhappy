const { chromium } = require('playwright-core');
const assert = require('node:assert/strict');
(async () => {
  const b = await chromium.launch({ channel: 'chrome', headless: true });
  try {
    for (const [width, height, choice] of [
      [390, 844, 2],
      [1366, 768, 1],
      [740, 360, 0],
      [320, 568, 0],
    ]) {
      const p = await b.newPage({ viewport: { width, height }, reducedMotion: 'reduce' });
      const errors = [];
      p.on('pageerror', (e) => errors.push(e));
      p.setDefaultTimeout(2400);
      await p.goto(process.argv[2] || require('node:url').pathToFileURL('微光.html').href);
      const shot = async (label) => p.screenshot({ path: '.qa/' + label + width + '.jpg', quality: 80 });
      const tap = async (a) =>
        p
          .locator('[data-act="' + a + '"]')
          .last()
          .click();
      await tap('audio');
      await tap('audio');
      await tap('profile');
      await tap('start');
      for (let step = 0; step < 18; step++) {
        if ([0, 5, 11, 15].includes(step)) await shot('scene' + step + '-');
        if (step === 3) {
          await p.reload();
          await tap('start');
        }
        if ([5, 8].includes(step)) await tap('choose:' + choice);
        else if (step === 11) await p.locator('.touch').click();
        else await tap('advance');
      }
      await tap('moodSet:2');
      await tap('close');
      await shot('room');
      await tap('collect');
      for (const k of [1, 2, 0]) await tap('note:' + k);
      await tap('fold');
      await tap('stars');
      await tap('sky:rain');
      await tap('chat');
      await tap('say:0');
      await p.waitForTimeout(450);
      assert.match(await p.innerText('#log'), /说话/);
      await shot('chat');
      await p.fill('#msg', '我不想活了');
      await p.press('#msg', 'Enter');
      assert.match(await p.innerText('dialog'), /急救/);
      await tap('close');
      await tap('journal');
      await tap('test');
      await p.check('input[name=q0][value="1"]');
      await p.check('input[name=q1][value="2"]');
      await p.click('#testForm button');
      assert.match(await p.innerText('dialog'), /3 \/ 6/);
      await tap('close');
      await tap('journal');
      assert.equal(await p.locator('[data-act="test"]').count(), 0);
      await tap('close');
      await p.reload();
      await tap('start');
      assert.match(await p.innerText('body'), /和小满聊天/);
      const data = await p.evaluate(() => JSON.parse(localStorage.getItem('glimmer.demo.v1')));
      assert.equal(data.visits.length, 1);
      assert.equal(Object.keys(data.gifts).length, 1);
      assert.equal(data.done, true);
      await tap('settings');
      await tap('confirmClear');
      await tap('clear');
      await p.waitForTimeout(300);
      assert.equal(await p.locator('[data-act=start]').innerText(), '开始故事');
      assert.deepEqual(errors, []);
      console.log('PASS', width, height);
      await p.close();
    }
  } finally {
    await b.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
