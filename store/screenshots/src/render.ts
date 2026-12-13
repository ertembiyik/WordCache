import { chromium } from "playwright-core";
import { $ } from "bun";
import { pathToFileURL } from "node:url";

const colors = {
  blue: ["#0a84ff", "#006bd7"],
  orange: ["#ff9230", "#c45400"],
  green: ["#30c759", "#07843c"],
};

type Frame = [string, string, string, keyof typeof colors, number, number, number];

const iphone: Frame[] = [
  ["words", "Look it up once.", "Keep it for good.", "blue", 91, 23, -3],
  ["capture", "Type it or say it.", "Get a card.", "blue", 91, 23, 3],
  ["swipe", "Swipe to", "practise.", "orange", 80, 22, -4],
  ["schedule", "Review just", "in time.", "orange", 95, 23, 2],
  ["statistics", "See what", "sticks.", "green", 90, 23, -3],
  ["private", "Your words.", "Your iCloud.", "green", 80, 22, 4],
];

const platforms = {
  iphone: { width: 1320, height: 2868, frames: iphone, bezel: "iphone-black" },
};

process.chdir(import.meta.dir + "/..");
const browser = await chromium.launch({ channel: "chrome" });
try {
  for (const [name, { width, height, frames, bezel }] of Object.entries(platforms)) {
    if (process.argv[2] && process.argv[2] !== name) continue;
    const page = await browser.newPage({ viewport: { width, height } });
    await page.goto(pathToFileURL(import.meta.dir + "/frame.html").href);
    const paths: string[] = [];
    for (const [index, frame] of frames.entries()) {
      const [slug, first, second, stage, size, top, tilt] = frame;
      const [color, ink] = colors[stage];
      const path = `out/${name}/${String(index + 1).padStart(2, "0")}-${slug}.png`;
      paths.push(path);
      await page.evaluate(async (data) => {
        const { name, slug, first, second, size, top, tilt, color, ink, bezel, index } = data;
        const body = document.body;
        body.className = name + " " + slug;
        body.style.cssText = `--width:${size}%;--top:${top}%;--tilt:${tilt}deg;--stage:${color};--ink:${ink}`;
        const wave = index % 2 ? "M0 1810 C480 2290 840 1470 1320 990" : "M0 990 C480 510 840 1330 1320 1810";
        document.querySelector("#wave")!.setAttribute("d", wave + "V2868H0Z");
        document.querySelector("span")!.textContent = first;
        document.querySelector("strong")!.textContent = second;
        document.querySelector<HTMLImageElement>(".screen")!.src = `../raw/${name}/${slug}.png`;
        document.querySelector<HTMLImageElement>(".rim")!.src = `../../../site/src/assets/apple/${bezel}.webp`;
        await Promise.all([...document.images].map(image => image.decode()));
        if (document.querySelector("h1")!.scrollWidth > innerWidth) throw Error(slug);
      }, { name, slug, first, second, size, top, tilt, color, ink, bezel, index });
      const png = await page.screenshot({ path });
      if (png.readUInt32BE(16) !== width || png.readUInt32BE(20) !== height || png[25] !== 2) {
        throw new Error(`Expected ${width}×${height} RGB PNG at ${path}`);
      }
    }
    await page.close();
    await $ `magick montage ${paths} -tile ${frames.length}x1 -background white -geometry x840+8+0 -alpha off PNG24:out/${name}.png`;
  }
} finally {
  await browser.close();
}
