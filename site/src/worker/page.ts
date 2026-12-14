import { html, raw } from "hono/html";
import { appStore } from "../app-store";
import siteCSS from "../styles/site.css?raw";
import packCSS from "../styles/pack.css?raw";
import { folder, pair, tint } from "./cover";
import type { Pack } from "./pack";

export function packPage(id: string, pack: Pack) {
  const { title, author, cards, reminders, learn, speak } = pack;
  const url = "https://wordcache.app/p/" + id;
  const count = cards.length;
  const study = reminders?.length ? `${reminders.length} × a day` : "—";
  const description = `${count} ${count === 1 ? "word" : "words"}${author ? ` from ${author}` : ""} · ${pair(pack)} · WordCache`;
  return html`<!doctype html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
    <meta name="robots" content="noindex" />
    <meta name="color-scheme" content="light dark" />
    <title>${title} · WordCache</title>
    <meta property="og:title" content="${title}" />
    <meta property="og:description" content="${description}" />
    <meta property="og:type" content="website" />
    <meta property="og:url" content="${url}" />
    <meta property="og:site_name" content="WordCache" />
    <meta property="og:image" content="${url}.png" />
    <meta property="og:image:width" content="1200" />
    <meta property="og:image:height" content="630" />
    <meta property="og:image:alt" content="${title} · ${pair(pack)}" />
    <meta name="twitter:card" content="summary_large_image" />
    <meta name="twitter:image" content="${url}.png" />
    <link rel="icon" href="/favicon.png" />
    <style>${raw(siteCSS)}${raw(packCSS)}</style>
  </head>
  <body>
    <main class="wrap pack" style="--tint:${tint(pack)}">
      <a href="/" class="brand"><img src="/favicon.png" width="26" height="26" alt="">WordCache</a>
      <div class="cover">${raw(folder(pack))}</div>
      <h1 dir="auto">${title}</h1>
      <p>${pair(pack)} · ${count} ${count === 1 ? "word" : "words"}</p>
      ${author ? html`<p>By <bdi>${author}</bdi></p>` : ""}
      ${reminders?.length ? html`<p>Suggested practice · ${study}</p>` : ""}
      <div class="actions-row">
        <a class="button" href="wordcache://p/${id}">Open in WordCache</a>
        <a class="button button-quiet" href="${appStore}">Get the app</a>
      </div>
      <a class="download" href="/p/${id}.wordpack" download>Download .wordpack</a>
      <section aria-label="Practice cards">
        <button type="button" id="card" aria-pressed="false">
          <bdi lang="${learn}" aria-live="polite">${cards[0]?.word}</bdi>
          <span>Tap to flip</span>
        </button>
        <div class="controls" ${count === 1 ? "hidden" : ""}>
          <button type="button" aria-label="Previous card" id="prev">←</button>
          <output>1 / ${count}</output>
          <button type="button" aria-label="Next card" id="next">→</button>
        </div>
      </section>
      <ul>
        ${cards.map(({ word, translation }) => html`
          <li><bdi lang="${learn}">${word}</bdi><bdi lang="${speak}">${translation}</bdi></li>`)}
      </ul>
    </main>
    <script type="module">
      const rows = document.querySelectorAll(".pack li");
      const card = document.querySelector("#card");
      let index = 0;
      function show(back) {
        const text = rows[index].children[Number(back)];
        card.firstElementChild.textContent = text.textContent;
        card.firstElementChild.lang = text.lang;
        card.setAttribute("aria-pressed", String(back));
        card.lastElementChild.textContent = back ? "Flip back" : "Tap to flip";
        document.querySelector("output").textContent = (index + 1) + " / " + rows.length;
      }
      card.onclick = () => show(card.getAttribute("aria-pressed") === "false");
      function move(step) {
        index = (index + step + rows.length) % rows.length;
        show(false);
      }
      document.querySelector("#prev").onclick = () => move(-1);
      document.querySelector("#next").onclick = () => move(1);
    </script>
  </body>
</html>`;
}
