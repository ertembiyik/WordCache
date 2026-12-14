import type { Pack } from "./pack";

const colors = {
  indigo: "#6761df", blue: "#3286ed", teal: "#46b6c6", mint: "#38b99c",
  yellow: "#f4c430", orange: "#fa9039", pink: "#ed4764", purple: "#b64bda",
};
const paths = {
  "rectangle.stack.fill": "M7 3h10M5 6h14M3 10h18v11H3z",
  "sun.max.fill": "M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0M12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2",
  "fork.knife": "M4 2v7q3 4 6 0V2M7 2v20M19 2q-5 4-4 12h4V2v20",
  airplane: "M11 3q1-2 2 0l1 6 8 5v1l-8-2-1 6 3 2-4-1-4 1 3-2-1-6-8 2v-1l8-5z",
  "house.fill": "M2 11 12 2l10 9M5 9v12h5v-7h4v7h5V9",
  "briefcase.fill": "M2 7h20v13H2zM8 7V4h8v3M2 12h20m-10 0v2",
  "heart.fill": "M12 21 3 12C-2 5 7 0 12 7c5-7 14-2 9 5z",
  "bubble.left.and.bubble.right.fill": "M3 3h13v10H9l-4 3v-3H3zM19 8h3v10h-2v3l-4-3h-5",
  "bolt.fill": "M14 2 4 14h7l-1 8 10-13h-7z",
  "book.fill": "M12 6Q7 3 2 5v15q5-2 10 1 5-3 10-1V5q-5-2-10 1v15",
  "star.fill": "M12 2l3 7h7l-6 5 2 7-6-4-6 4 2-7-6-5h7z",
  "music.note": "M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0V5l11-2v13a3 3 0 1 1-6 0 3 3 0 0 1 6 0",
  "globe.americas.fill": "M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M2 12h20M12 2q-9 10 0 20 9-10 0-20",
  "graduationcap.fill": "M1 9l11-6 11 6-11 6zM5 12v6q7 5 14 0v-6M22 10v7",
  "leaf.fill": "M3 21 16 8M6 17Q0 5 21 3q0 20-15 14",
  "cup.and.saucer.fill": "M3 7h14v6a6 6 0 0 1-6 6H9a6 6 0 0 1-6-6zM17 8q10 2 0 7M2 22h18M8 2v1m5-1v1",
} satisfies Record<NonNullable<Pack["icon"]>, string>;

export function tint({ color = "indigo" }: Pack) {
  return color.startsWith("#") ? color : colors[color as keyof typeof colors];
}

export function folder(pack: Pack) {
  const color = tint(pack);
  const ink = pack.color?.startsWith("#") && [1,3,5].reduce((sum, i, n) =>
    sum + [3,6,1][n]! * parseInt(color.slice(i, i+2), 16), 0) > 1700 ? "#343438" : "#fff";
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 264" aria-hidden="true">
    <defs><linearGradient id="shine" x2="0" y2="1"><stop stop-color="#fff" stop-opacity=".32"/><stop offset="1" stop-color="#fff" stop-opacity=".02"/></linearGradient></defs>
    <path d="M10 43Q10 16 37 16H118Q139 16 151 39H275Q310 39 310 74V209H10Z" fill="${color}"/>
    <rect x="10" y="39" width="300" height="183" rx="34" fill="#000" opacity=".13"/>
    <rect x="39" y="52" width="244" height="160" rx="18" fill="#eee" transform="rotate(-5 160 130)"/>
    <rect x="31" y="55" width="256" height="160" rx="18" fill="white" transform="rotate(4 160 130)"/>
    <rect x="10" y="74" width="300" height="172" rx="34" fill="${color}"/>
    <rect x="12" y="76" width="296" height="168" rx="32" fill="url(#shine)" stroke="#fff" stroke-opacity=".35" stroke-width="4"/>
    <path transform="translate(112 112) scale(4)" d="${paths[pack.icon ?? "rectangle.stack.fill"]}" fill="none" stroke="${ink}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
  </svg>`;
}

const names = new Intl.DisplayNames(["en"], { type: "language" });
function language(code: string) {
  try { return names.of(code) ?? code; }
  catch (error) {
    if (error instanceof RangeError) return code;
    throw error;
  }
}
export function pair(pack: Pack) {
  return language(pack.learn) + " → " + language(pack.speak);
}
