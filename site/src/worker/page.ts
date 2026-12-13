import { html, raw } from "hono/html";
import { appStore } from "../app-store";
import siteCSS from "../styles/site.css?raw";
import packCSS from "../styles/pack.css?raw";
import type { Pack } from "./pack";

export function packPage(id: string, { title, author, cards, reminders, learn, speak }: Pack) {
  const count = cards.length;
  const study = reminders?.length ? `${reminders.length} × a day` : "—";
  const description = `${count} ${count === 1 ? "word" : "words"}${author ? ` from ${author}` : ""} · WordCache`;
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
    <link rel="icon" href="/favicon.png" />
    <style>${raw(siteCSS)}${raw(packCSS)}</style>
  </head>
  <body>
    <main class="wrap pack">
      <div class="fan" aria-hidden="true" lang="${learn}">
        ${cards.slice(0, 3).map(({ word }) => html`<div><bdi>${word}</bdi></div>`)}
      </div>
      <h1 dir="auto">${title}</h1>
      <p>A pack of words for WordCache</p>
      <div class="actions-row">
        <a class="button" href="wordcache://p/${id}">Open in WordCache</a>
        <a class="button button-quiet" href="${appStore}">Get the app</a>
      </div>
      <dl>
        <div><dt>From</dt><dd dir="auto">${author ?? "—"}</dd></div>
        <div><dt>Words</dt><dd>${count}</dd></div>
        <div><dt>Study</dt><dd>${study}</dd></div>
      </dl>
      <ul>
        ${cards.map(({ word, translation }) => html`
          <li><bdi lang="${learn}">${word}</bdi><bdi lang="${speak}">${translation}</bdi></li>`)}
      </ul>
    </main>
  </body>
</html>`;
}
