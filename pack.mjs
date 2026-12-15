import { readFileSync, writeFileSync } from 'node:fs';
const read = (f) => readFileSync(f, 'utf8');
const embed = (s) =>
  s.replace(
    /assets\/(rain\.png|dusk\.png|sunset\.png|title\.woff2)/g,
    (f) =>
      'data:' +
      (f.endsWith('png') ? 'image/png' : 'font/woff2') +
      ';base64,' +
      readFileSync(f).toString('base64'),
  );
const html = read('index.html')
  .replace('<link rel="stylesheet" href="style.css" />', () => '<style>' + read('style.css') + '</style>')
  .replace('<script src="app.js"></script>', () => '<script>' + read('app.js') + '</script>')
  .replace('</head>', () => '<!-- ' + read('assets/OFL.txt') + ' -->\n</head>');
writeFileSync('微光.html', embed(html));
