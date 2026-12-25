// Opens the companion page as a phone would, saves notes through it and pictures it. Run while probe.tscn is up:
//   node tools/companion_probe/phone.js http://127.0.0.1:8765 shot.png
const {chromium} = require("playwright");

(async () => {
  const [url, shot] = process.argv.slice(2);
  const browser = await chromium.launch();
  const page = await browser.newPage({viewport: {width: 390, height: 844}, deviceScaleFactor: 2});
  const errors = [];
  page.on("pageerror", e => errors.push(String(e)));
  await page.goto(url);
  await page.waitForFunction(() => document.getElementById("place").textContent !== "Waiting for the game");
  await page.click("#tags >> text=Funny");
  await page.fill("#text", "The goat line needs a second joke <b>&");
  await page.click("#tags >> text=Needs more");
  await page.click("#send");
  await page.waitForTimeout(3000);
  await page.screenshot({path: shot});
  console.log("PAGE ERRORS:", JSON.stringify(errors), "|", await page.textContent("#said"));
  await browser.close();
})();
