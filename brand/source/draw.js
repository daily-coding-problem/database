// Draws the banner from the column lists capture.sh saved: a still (banner.png) and
// the frames of the moving one, listed in frames.txt for ffmpeg.
// usage: node draw.js <capture dir>
const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const puppeteer = require('puppeteer-core');

const dir = path.resolve(process.argv[2]);
const asset = f => pathToFileURL(path.join(__dirname, 'assets', f)).href;
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

// Keeps each table's name and its Column, Type, Collation and Nullable cells. The
// Default cells do not fit the window, and the sections after the columns
// ("Referenced by") name the subscriber tables, which the banner must not show.
function columns(file) {
  const tables = [];
  let table;
  for (const line of fs.readFileSync(path.join(dir, file), 'utf8').split('\n')) {
    const title = line.match(/^\s*Table "(.+)"$/);
    if (title) tables.push((table = [`<span class="hi">Table "${esc(title[1])}"</span>`]));
    else if (table && (line.includes('|') || /^-+\+/.test(line))) {
      const cells = line.slice(0, Math.max(line.lastIndexOf('|'), line.lastIndexOf('+'))).trimEnd();
      table.push(table.length < 3 ? `<span class="dim">${esc(cells)}</span>` : esc(cells));
    } else table = undefined;
  }
  // Three lines are only the title, the header and the rule: the columns went missing.
  if (!tables.length || tables.some(t => t.length <= 3)) throw new Error(`no column list in ${file}`);
  return tables.map(t => t.join('\n')).join('\n\n');
}

const items = [
  { label: 'Problems', command: "-c '\\d leetcode.problems'", file: 'problems.txt',
    caption: 'Stores each problem with its difficulty, topics and hints' },
  { label: 'Study plans', command: "-c '\\d leetcode.study_plans' -c '\\d leetcode.study_plan_problems'",
    file: 'study-plans.txt', caption: 'Groups problems into study plans by category' },
  { label: 'Scheduled jobs', command: "-c '\\d cron_jobs'", file: 'jobs.txt',
    caption: 'Records each job’s schedule and last run' },
].map(i => ({ ...i, lines: columns(i.file).split('\n') }));

const css = `
@font-face{font-family:LibreFranklin;src:url(${asset('LibreFranklin.ttf')});font-weight:100 900}
@font-face{font-family:GM;src:url(${asset('GeistMono-Variable.woff2')});font-weight:100 900}
*{box-sizing:border-box;margin:0;padding:0}
body{width:1600px;height:800px;background:#FFCDB8;color:#17121F;font-family:LibreFranklin;overflow:hidden;position:relative;-webkit-font-smoothing:antialiased}
.box{position:absolute;inset:0;border:4px solid #17121F}
.left{position:absolute;left:56px;top:48px;width:392px;bottom:108px}
.org{display:flex;align-items:center;gap:20px;font-size:22px;font-weight:500}
.org img{width:58px;height:58px;display:block;margin:-7px}
.name{font-size:58px;font-weight:800;letter-spacing:-.035em;line-height:1.08;margin-top:22px}
.sub{font-size:26px;line-height:1.25;color:#17121F;margin-top:12px;text-wrap:balance}
.rule{height:4px;background:#17121F;margin:22px 0 18px}
.item{height:62px;display:flex;align-items:center;font-size:31px;font-weight:500;color:#17121F;padding-left:20px;margin-left:-4px}
.item.on{background:#5145DD;color:#fff;font-weight:700;box-shadow:inset 0 0 0 4px #17121F}
.win{position:absolute;left:484px;top:40px;width:1076px;height:644px;overflow:hidden;border:2px solid #17121F;background:#17121F}
.bar{height:60px;display:flex;align-items:center;padding:0 28px;font:500 21px GM;border-bottom:2px solid #3B3366;color:#fff;white-space:pre}
.bar b{color:#A79FF8;font-weight:600}
.body{padding:22px 24px;font:400 21.8px/35px GM;white-space:pre;color:#EDEAFB}
.dim{color:#9A93BE}.hi{color:#A79FF8}
.entry{position:absolute;left:56px;bottom:48px;display:flex}
.entry i{width:46px;height:46px;margin:0 -4px 0 0;border:4px solid #17121F;background:#fff;font:800 29px/38px LibreFranklin;text-align:center}
.entry i:last-child{background:linear-gradient(#fff,#fff) 50% 78%/52% 4px no-repeat #5145DD}
.cap{position:absolute;left:484px;width:1076px;top:706px;text-align:center;font-size:31px;font-weight:500;letter-spacing:-.005em}
`;

const page = (index, shown) => {
  const item = items[index];
  return `<!doctype html><meta charset=utf8><style>${css}</style><div class="box"></div>
<div class="left"><div class="org"><img src="${asset('avatar.png')}">Daily Coding Problem</div><div class="name">Database</div><div class="sub">The PostgreSQL schema behind Daily Coding Problem</div><div class="rule"></div>${items.map((x, j) => `<div class="item${j === index ? ' on' : ''}">${x.label}</div>`).join('')}</div><div class="entry"><i>D</i><i>A</i><i>T</i><i>A</i><i>B</i><i>A</i><i>S</i><i></i></div>
<div class="win"><div class="bar"><b>$ </b>psql ${item.command}</div><div class="body">${item.lines.slice(0, Math.ceil(item.lines.length * shown)).join('\n')}</div></div>
<div class="cap">${item.caption}</div>`;
};

// CHROME names the browser; otherwise the headless shell Playwright installed is used.
function chrome() {
  if (process.env.CHROME) return process.env.CHROME;
  const home = process.env.HOME;
  for (const cache of [`${home}/Library/Caches/ms-playwright`, `${home}/.cache/ms-playwright`]) {
    if (!fs.existsSync(cache)) continue;
    for (const build of fs.readdirSync(cache).filter(d => d.startsWith('chromium_headless_shell-')).sort().reverse()) {
      for (const sub of fs.readdirSync(path.join(cache, build))) {
        const exe = path.join(cache, build, sub, 'chrome-headless-shell');
        if (fs.existsSync(exe)) return exe;
      }
    }
  }
  throw new Error('no headless Chrome found: set CHROME to its path');
}

(async () => {
  const browser = await puppeteer.launch({ executablePath: chrome(), headless: 'shell', args: ['--hide-scrollbars', '--allow-file-access-from-files'] });
  try {
    const tab = await browser.newPage();
    await tab.setViewport({ width: 1600, height: 800 });
    const html = path.join(dir, 'banner.html');
    const shot = async (index, shown, name) => {
      fs.writeFileSync(html, page(index, shown));
      await tab.goto(pathToFileURL(html).href, { waitUntil: 'load' });
      await tab.evaluate(() => document.fonts.ready);
      // A column list wider or taller than the window would be silently cut off.
      const faults = await tab.evaluate(() => {
        const out = [];
        const body = document.querySelector('.body');
        const win = document.querySelector('.win').getBoundingClientRect();
        if (body.scrollWidth > body.clientWidth) out.push('window text too wide');
        if (body.getBoundingClientRect().bottom > win.bottom) out.push('window text too tall');
        const bar = document.querySelector('.bar');
        if (bar.scrollWidth > bar.clientWidth) out.push('command too wide');
        if (document.querySelector('.cap').scrollHeight > 60) out.push('caption wraps');
        return out;
      });
      if (faults.length) throw new Error(`${items[index].label}: ${faults.join(', ')}`);
      await tab.screenshot({ path: path.join(dir, name) });
    };

    await shot(0, 1, 'banner.png');
    let frames = '';
    let n = 0;
    let last;
    for (let i = 0; i < items.length; i++) {
      for (const [shown, seconds] of [[0.12, 0.35], [0.4, 0.3], [0.7, 0.3], [1, 2.1]]) {
        last = `frame-${String(n++).padStart(2, '0')}.png`;
        await shot(i, shown, last);
        frames += `file '${last}'\nduration ${seconds}\n`;
      }
    }
    // ffmpeg's concat list ignores the last duration unless the file is named again.
    fs.writeFileSync(path.join(dir, 'frames.txt'), `${frames}file '${last}'\n`);
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error.message);
  process.exit(1);
});
