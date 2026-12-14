import { Resvg, initWasm } from "@resvg/resvg-wasm";
import wasm from "@resvg/resvg-wasm/index_bg.wasm";
import font from "@expo-google-fonts/inter/700Bold/Inter_700Bold.ttf?inline";
import { folder, pair, tint } from "./cover";
import type { Pack } from "./pack";

let ready: Promise<void> | undefined;
const bytes = Uint8Array.from(atob(font.slice(font.indexOf(",") + 1)), c => c.charCodeAt(0));

function label(text: string, y: number, size: number, width: number) {
  const clean = text.replace(/[\p{Cc}\p{Cf}]/gu, " ").trim();
  const clipped = clean.length > width ? clean.slice(0, width-1) + "…" : clean;
  const escaped = clipped.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");
  return `<text x="600" text-anchor="middle" y="${y}" font-size="${Math.min(size, 560 / Math.max(1, clipped.length * .76))}" fill="#191922">${escaped}</text>`;
}

export async function image(pack: Pack) {
  await (ready ??= initWasm(wasm));
  const supported = (s: string) => /^[\p{Script=Latin}\p{Script=Cyrillic}\p{Script=Greek}\p{Script=Common}\p{M}]+$/u.test(s) && !/\p{Extended_Pictographic}/u.test(s);
  const title = supported(pack.title) ? pack.title : pair(pack);
  const subtitle = title === pack.title ? pair(pack) : "";
  const count = pack.cards.length;
  const by = pack.author && supported(pack.author) ? "  ·  " + pack.author : "";
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="630" font-family="Inter" font-weight="700">
    <rect width="1200" height="630" fill="white"/>
    <rect width="1200" height="630" fill="${tint(pack)}" opacity=".17"/>
    <circle cx="600" cy="210" r="510" fill="${tint(pack)}" opacity=".06"/>
    <circle cx="600" cy="210" r="398" fill="${tint(pack)}" opacity=".08"/>
    ${label(title, 416, 77, 34)}
    ${label([subtitle, count + (count === 1 ? " word" : " words")].filter(Boolean).join("  ·  "), 480, 34, 42)}
    ${label("WordCache" + by, 574, 26, 42)}
    <g transform="translate(424 35) rotate(-6 176 145) scale(1.1)">${folder(pack).replace('<svg ', '<svg width="320" height="264" ')}</g>
  </svg>`;
  const renderer = new Resvg(svg, { font: { fontBuffers: [bytes], defaultFontFamily: "Inter" } });
  try {
    const png = renderer.render();
    try { return new Uint8Array(png.asPng()); }
    finally { png.free(); }
  } finally { renderer.free(); }
}
