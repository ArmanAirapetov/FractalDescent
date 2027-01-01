// Run from the project root with Playwright installed and output/web served locally.
const {chromium} = require('playwright');
const assert = require('node:assert/strict');
const {pathToFileURL} = require('node:url');

async function verify(browser, url, speeds = false) {
  const page = await browser.newPage({viewport: {width: 420, height: 900}, hasTouch: true});
  const failures = [];
  const wait = ms => page.waitForTimeout(ms);
  const tap = async (x, y) => {
    await page.touchscreen.tap(x + 8, y);
    await wait(350);
  };
  const key = k => page.keyboard.press(k);
  const frame = async () => {
    await wait(450);
    return page.screenshot();
  };
  const loaded = async () => {
    await page.waitForFunction(() => !document.querySelector('#status'), null, {timeout: 45000});
    await wait(2100);
  };
  page.on('pageerror', e => failures.push(e));
  page.on('console', e => {
    if (e.type() === 'error') failures.push(e.text());
    if (/PERF |FLIGHT |QUALITY |ERROR/.test(e.text())) console.log(e.text());
  });
  // Tap both the sample and stream outputs without changing the game mix.
  await page.addInitScript(() => {
    const connect = AudioNode.prototype.connect;
    AudioNode.prototype.connect = function(dest, ...rest) {
      if (dest === this.context.destination) {
        window.meter ??= this.context.createAnalyser();
        window.meter.fftSize = 8192;
        connect.call(this, window.meter);
      }
      return connect.call(this, dest, ...rest);
    };
  });
  async function level(label) {
    const rms = await page.evaluate(() => {
      const samples = new Float32Array(window.meter.fftSize);
      window.meter.getFloatTimeDomainData(samples);
      return Math.sqrt(samples.reduce((a,b) => a+b*b, 0) / samples.length);
    });
    console.log(label, 'RMS', rms.toFixed(6));
    return rms;
  }

  console.log('BUILD', new URL(url).protocol);
  await page.goto(url);
  await loaded();
  if (speeds) {
    // The first sample after switching profiles can still include a resize.
    // At 8x allow additional complete measurement windows for steady flight.
    const windows = Number(process.env.FLIGHT_WINDOWS || 1);
    assert(Number.isSafeInteger(windows) && windows > 0);
    async function sample(profile, speed) {
      for (let i = 0; i < (speed === '8.0' ? windows : 1); i++) {
        await page.waitForEvent('console', {
          predicate: m => m.text().includes('profile=' + profile + ' cruise=' + speed),
          timeout: 9000
        });
      }
    }
    for (let world = 0; world < 3; world++) {
      await tap(201,795);
      for (const [keys, target] of [['---','0.25'], ['r','1.0'], ['====','2.0'], ['========','4.0'], ['='.repeat(16),'8.0']]) {
        for (const k of keys) {
          await key(k);
          await wait(65);
        }
        await sample('Performance', target);
      }
      await tap(363,60);
      await tap(310,300);
      await tap(205,373);
      await sample('Ultra', '8.0');
      await tap(363,60);
      await tap(201,300);
      await tap(203,807);
      await tap(350,519);
    }
    await page.close();
    assert.deepEqual(failures, []);
    return;
  }
  assert.equal(await level('Before gesture'), 0);
  await tap(330,60);
  await tap(314,356);
  await tap(250,410);
  const sliders = () => page.screenshot({clip: {x: 255, y: 404, width: 6, height: 6}});
  const custom = await sliders();
  await tap(290,298);
  await wait(1100);
  assert(await level('Menu') > .0003);
  await tap(200,571);
  await wait(1200);
  assert.equal(await level('Muted'), 0);
  await tap(200,571);
  await tap(353,459);
  await tap(206,793);
  await wait(3800);
  assert(await level('Flight') > .0003);
  await key('0');
  await wait(3300);
  await key('p');
  await wait(450);
  await tap(200,702);
  await tap(190,130);
  assert((await frame()).equals(await frame()), 'Frozen preview moved');
  await tap(190,130);
  await tap(355,251);
  await tap(314,301);
  await key('Enter');
  await key('r');
  await wait(6400);
  await page.reload();
  await loaded();
  await tap(331,60);
  // Compare just the opaque mint part of the thumb against the restored setting.
  const restored = await sliders();
  assert(custom.equals(restored), 'Custom setting lost after reload');
  await tap(286,300);
  await wait(1200);
  assert(await level('Restored') > .0003);
  await page.close();
  assert.deepEqual(failures, []);
  console.log('Frozen preview and audio passed. Browser errors', failures.length);
}

(async () => {
  const browser = await chromium.launch({headless: true, executablePath: process.env.CHROME,
    args: ['--enable-gpu', '--use-gl=angle', '--use-angle=gl', '--ignore-gpu-blocklist',
           '--ozone-platform=x11', '--autoplay-policy=user-gesture-required']});
  try {
    const hosted = process.argv[2] || 'http://127.0.0.1:8264/';
    if (process.env.FLIGHT_SPEEDS) {
      await verify(browser, hosted, true);
    } else {
      await verify(browser, pathToFileURL('output/FractalDescent.html').href);
      await verify(browser, hosted);
    }
  } finally {
    await browser.close();
  }
})().catch(e => { console.error(e); process.exitCode = 1; });
