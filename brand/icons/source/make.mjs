// Turns the 3D scene and the one-colour drawing into the PNG files in brand/icons.
//   cd brand/icons/source && npm install --no-save three@0 playwright && node make.mjs
// Afterwards run `dart run tool/brand.dart` in apps/app, which copies them into the app.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.join(here, '..');
const types = { '.html': 'text/html', '.js': 'text/javascript' };

const server = createServer(async (request, response) => {
  const file = path.join(here, new URL(request.url, 'http://x').pathname);
  try {
    const body = await readFile(file);
    response.writeHead(200, { 'content-type': types[path.extname(file)] ?? 'application/octet-stream' });
    response.end(body);
  } catch {
    response.writeHead(404).end();
  }
}).listen(0, '127.0.0.1');
await new Promise((ready) => server.once('listening', ready));
const base = `http://127.0.0.1:${server.address().port}`;

const browser = await chromium.launch({
  args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
});

async function scene(mode, size, name, clear) {
  const page = await browser.newPage({ viewport: { width: size, height: size } });
  await page.goto(`${base}/icon.html?m=${mode}`);
  await page.waitForFunction("document.title === 'done'", null, { timeout: 80000 });
  // iPhone refuses an icon with transparency, so the square icon gets its yellow here.
  if (!clear) await page.evaluate("document.body.style.background = '#FFC531'");
  await page.screenshot({ path: path.join(out, name), omitBackground: clear });
}

async function drawing(name, size) {
  const page = await browser.newPage({ viewport: { width: size, height: size } });
  const svg = await readFile(path.join(out, `${name}.svg`), 'utf8');
  await page.setContent(`<style>*{margin:0}svg{display:block;width:100vw;height:100vh}</style>${svg}`);
  await page.screenshot({ path: path.join(out, `${name}_${size}.png`), omitBackground: true });
}

await Promise.all([
  scene('icon', 1024, 'icon_1024.png', false),
  scene('android', 432, 'android_foreground_432.png', true),
  drawing('android_one_colour', 432),
]);
await browser.close();
server.close();
