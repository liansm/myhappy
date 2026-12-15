const { chromium } = require('playwright-core');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  const p = await browser.newPage();
  p.on('pageerror', console.log);
  await p.goto(process.argv[2] || require('node:url').pathToFileURL('index.html').href);
  await p.evaluate(() => document.fonts.ready);
  for (let [width, height] of [
    [1280, 720],
    [390, 844],
  ]) {
    await p.setViewportSize({ width, height });
    await p.waitForTimeout(850);
    await p.screenshot({ path: '.qa/title' + width + '.jpg', quality: 84 });
  }
  await browser.close();
})();
