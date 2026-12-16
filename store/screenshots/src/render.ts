import { listings, macPractice, packHeadlines, watchHeadlines } from "./copy";
import { chromium } from "playwright-core";
import { $ } from "bun";
import { pathToFileURL } from "node:url";

const colors = {
  blue: ["#0a84ff", "#006bd7"],
  orange: ["#ff9230", "#c45400"],
  green: ["#30c759", "#07843c"],
};

type Frame = [slug: string, first: string, second: string, stage: keyof typeof colors, width: number, top: number, tilt: number, support?: string];

const language = process.argv[3] ?? "en";
const copy = listings[language];
if (!copy) throw new Error(`Unknown listing ${language}`);
const [words, capture, swipe, schedule, statistics, privacy, question, answer] = copy;
const [title, subtitle, support] = words;
const [topic, packs] = packHeadlines[language];
const selected = new Set(process.argv.slice(4));

const iphone: Frame[] = [
  ["words", title, subtitle, "blue", 74, 27, -3, support],
  ["packs", topic, packs, "blue", 78, 23, 3],
  ["capture", capture[0], capture[1], "blue", 91, 23, 3],
  ["swipe", swipe[0], swipe[1], "orange", 80, 22, -4],
  ["schedule", schedule[0], schedule[1], "orange", 95, 23, 2],
  ["statistics", statistics[0], statistics[1], "green", 92, 30, -3],
  ["private", privacy[0], privacy[1], "green", 77, 23, 4],
];

const duo: Frame[] = [
  ["words", title, subtitle, "blue", 74, 17.5, -1.4],
  ["packs", topic, packs, "blue", 74, 17.5, 1.4],
  ["learn", question[0], question[1], "orange", 74, 17.5, -1.4],
];

const ipad: Frame[] = [
  ["words", title, subtitle, "blue", 87, 26, -2],
  ["packs", topic, packs, "blue", 87, 26, 2],
  ["question", question[0], question[1], "orange", 80, 26, 2],
  ["answer", answer[0], answer[1], "orange", 84, 34, -2],
  ["statistics", statistics[0], statistics[1], "green", 88, 30, -2],
];

const [progress, practice, list] = watchHeadlines[language];
const watch: Frame[] = [
  ["statistics", progress, "", "green", 80, 15, 0],
  ["game", practice, "", "orange", 80, 15, 0],
  ["words", list, "", "blue", 80, 15, 0],
];

const mac: Frame[] = [
  ["words", title, subtitle, "blue", 94, 4, -1.5, support],
  ["packs", topic, packs, "blue", 77, 18, -1],
  ["learn", macPractice[language][0], macPractice[language][1], "orange", 80, 17, 1],
  ["statistics", statistics[0], statistics[1], "green", 78, 17, -1],
];

const platforms = {
  iphone: { width: 1320, height: 2868, frames: iphone, bezel: "iphone-black" },
  duo: { width: 2853, height: 2007, frames: duo, bezel: null },
  ipad: { width: 2064, height: 2752, frames: ipad, bezel: null },
  watch: { width: 422, height: 514, frames: watch, bezel: null },
  mac: { width: 2880, height: 1800, frames: mac, bezel: null },
};

process.chdir(import.meta.dir + "/..");
const browser = await chromium.launch({ channel: "chrome", args: ["--disable-gpu"] });
try {
  for (const [name, { width, height, frames, bezel }] of Object.entries(platforms)) {
    if (process.argv[2] && process.argv[2] !== name) continue;
    for (const slug of selected) {
      if (!frames.some(frame => frame[0] === slug)) throw new Error(`Unknown frame ${name}/${slug}`);
    }
    const page = await browser.newPage({ viewport: { width, height } });
    await page.goto(pathToFileURL(import.meta.dir + "/frame.html").href);
    const paths: string[] = [];
    for (const [index, frame] of frames.entries()) {
      const [slug, first, second, stage, size, top, tilt, support] = frame;
      const [color, ink] = colors[stage];
      const path = `out/${language}/${name}/${String(index + 1).padStart(2, "0")}-${slug}.png`;
      paths.push(path);
      if (selected.size && !selected.has(slug)) {
        if (!(await Bun.file(path).exists())) throw new Error(`Missing previously rendered frame ${path}`);
        continue;
      }
      await page.evaluate(async (data) => {
        const { language, name, slug, first, second, size, top, tilt, support, color, ink, bezel, index } = data;
        const body = document.body;
        document.documentElement.lang = language;
        document.querySelector("header")!.dir = language === "ar" ? "rtl" : "ltr";
        body.className = name + " " + slug;
        body.style.cssText = `--width:${size}%;--top:${top}%;--tilt:${tilt}deg;--stage:${color};--ink:${ink}`;
        const wave = index % 2 ? "M0 1810 C480 2290 840 1470 1320 990" : "M0 990 C480 510 840 1330 1320 1810";
        document.querySelector("#wave")!.setAttribute("d", wave + "V2868H0Z");
        document.querySelector("span")!.textContent = first;
        document.querySelector("strong")!.textContent = second;
        document.querySelector("p")!.textContent = support ?? "";
        for (const image of document.querySelectorAll<HTMLImageElement>(".screen")) {
          const scrolled = name === "ipad" && slug === "statistics" &&
            (language === "ar" || language === "hi") && image.closest(".totals");
          image.src = `../raw/${name !== "mac" || language !== "en" ? language + "/" : ""}${name}/${scrolled ? "totals" : slug}.png`;
        }
        const rim = document.querySelector<HTMLImageElement>(".rim");
        if (rim && bezel) rim.src = `../../../site/src/assets/apple/${bezel}.webp`;
        else rim?.remove();
        await Promise.all([...document.images].map(image => image.decode()));
        const heading = document.querySelector("header")!;
        const sideBySide = name === "duo" || (name === "mac" && slug !== "words");
        const limit = innerWidth * (name === "mac" && slug === "words" ? 0.44 : 0.9);
        function fit(parent: HTMLElement, selector: string) {
          parent.style.removeProperty("font-size");
          const widest = Math.max(...Array.from(selector ? parent.querySelectorAll(selector) : [parent], line => {
            const range = document.createRange();
            range.selectNodeContents(line);
            return range.getBoundingClientRect().width;
          }));
          const fontSize = parseFloat(getComputedStyle(parent).fontSize);
          if (widest > limit) parent.style.fontSize = `${fontSize * limit / widest}px`;
        }
        fit(heading, sideBySide ? "h1" : "span, strong");
        fit(heading.querySelector("p")!, "");
        const device = document.querySelector(".device")!.getBoundingClientRect();
        if (name === "duo" && (device.bottom > innerHeight || device.left < 0 || device.right > innerWidth)) {
          throw new Error(`Duo controls outside the canvas in ${language}/${slug}`);
        }
        const bounds = heading.getBoundingClientRect();
        if (bounds.left + heading.scrollWidth > innerWidth || (bounds.bottom >= device.top && bounds.right >= device.left && bounds.left <= device.right)) {
          throw new Error(`Headline clipped or overlapping the device in ${name}/${slug}`);
        }
      }, { language, name, slug, first, second, size, top, tilt, support, color, ink, bezel, index });
      const png = await page.screenshot({ path });
      if (png.readUInt32BE(16) !== width || png.readUInt32BE(20) !== height || png[25] !== 2) {
        throw new Error(`Expected ${width}×${height} RGB PNG at ${path}`);
      }
    }
    await page.close();
    await $ `magick montage ${paths} -tile ${frames.length}x1 -background white -geometry x${name === "watch" ? height : name === "duo" ? 480 : 840}+8+0 -alpha off -strip PNG24:out/${language}/${name}.png`;
  }
} finally {
  await browser.close();
}
