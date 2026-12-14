import { expect, test } from "bun:test";
import { testClient } from "hono/testing";
import app from "../src/worker";
import { InvalidPack, validatePack } from "../src/worker/pack";

const card = { word: "der Löffel", translation: "spoon" };
const pack = { wordcache: 1 as const, title: "Kitchen German", learn: "de", speak: "en", cards: [card] };

test("trims strings, counts code points and accepts the inclusive bounds", () => {
  const longCard = {
    word: "🍎".repeat(200), translation: "a".repeat(200),
    example: "b".repeat(300), exampleTranslation: "c".repeat(300),
  };
  const maximum = {
    ...pack, title: "🧂".repeat(80), author: "a".repeat(60), learn: "zh-Hant-TW",
    speak: "en-x-12345678-12345678-12345678-123", reminders: ["00:00", "23:59"], cards: [longCard],
  };
  expect(validatePack({ ...maximum, title: ` ${maximum.title}\n` })).toEqual(maximum);
  expect(validatePack({ ...pack, cards: Array(500).fill(card) }).cards).toHaveLength(500);
  expect(validatePack({ ...pack, reminders: [] }).reminders).toEqual([]);
  expect(validatePack({ ...pack, cards: [{ ...card, example: " x " }] }).cards[0]?.example).toBe("x");
  expect(validatePack(pack)).toEqual(pack);
});

test("keeps each cover field optional without adding defaults to older packs", () => {
  expect(validatePack(pack)).toStrictEqual(pack);
  expect(validatePack({ ...pack, color: "indigo" })).toStrictEqual({ ...pack, color: "indigo" });
  expect(validatePack({ ...pack, icon: "bubble.left.and.bubble.right.fill" }))
    .toStrictEqual({ ...pack, icon: "bubble.left.and.bubble.right.fill" });
});

test("requires exactly six ASCII hex digits after the color prefix", () => {
  for (const color of ["#000000", "#FFFFFF", "#aabbcc", "#1A2b3C"]) {
    expect(validatePack({ ...pack, color }).color).toBe(color);
  }
  for (const color of ["#abc", "#12345", "#1234567", "#12345678", "123456", "#12g456", "#１２３４５６", "#00ff00\n", " #00ff00", ["#00ff00"]]) {
    expect(() => validatePack({ ...pack, color })).toThrow(InvalidPack);
  }
});

test("keeps valid BCP 47 tags in their original form", () => {
  for (const tag of ["de-CH", "pt-BR", "zh-cmn-Hans", "x-local", "i-klingon", "sgn-BE-FR"]) {
    expect(validatePack({ ...pack, learn: tag }).learn).toBe(tag);
  }
});

const invalid: Record<string, unknown> = {
  null: null, array: [], string: "pack", empty: {}, version: { ...pack, wordcache: 2 },
  "string version": { ...pack, wordcache: "1" },
  "unknown field": { ...pack, extra: true }, "unknown card field": { ...pack, cards: [{ ...card, extra: 1 }] },
  "missing title": { ...pack, title: undefined }, "non-string title": { ...pack, title: 1 },
  "blank title": { ...pack, title: " \n" }, "long title": { ...pack, title: "🍎".repeat(81) },
  "unpaired surrogate": { ...pack, title: "\ud800" },
  "blank author": { ...pack, author: "  " }, "null author": { ...pack, author: null },
  "long author": { ...pack, author: "a".repeat(61) },
  "unknown color": { ...pack, color: "red" }, "null color": { ...pack, color: null },
  "padded color": { ...pack, color: " mint " }, "uppercase color": { ...pack, color: "BLUE" },
  "unknown icon": { ...pack, icon: "fork.knife.circle" }, "null icon": { ...pack, icon: null },
  "padded icon": { ...pack, icon: "airplane " }, "array icon": { ...pack, icon: ["star.fill"] },
  "short learn": { ...pack, learn: "a" }, "invalid learn": { ...pack, learn: "en_US" },
  "invalid speak": { ...pack, speak: "en--US" }, "missing speak": { ...pack, speak: undefined },
  "long speak": { ...pack, speak: "en-x-12345678-12345678-12345678-1234" },
  "non-array reminders": { ...pack, reminders: "12:00" }, "null reminders": { ...pack, reminders: null },
  "too many reminders": { ...pack, reminders: ["01:00", "02:00", "03:00"] },
  "bad hour": { ...pack, reminders: ["24:00"] }, "bad minutes": { ...pack, reminders: ["08:60"] },
  "short time": { ...pack, reminders: ["8:00"] }, "numeric time": { ...pack, reminders: [830] },
  "missing cards": { ...pack, cards: undefined }, "empty cards": { ...pack, cards: [] },
  "too many cards": { ...pack, cards: Array(501).fill(card) }, "null card": { ...pack, cards: [null] },
  "missing word": { ...pack, cards: [{ translation: "a" }] }, "missing translation": { ...pack, cards: [{ word: "a" }] },
  "blank word": { ...pack, cards: [{ ...card, word: " " }] },
  "long word": { ...pack, cards: [{ ...card, word: "a".repeat(201) }] },
  "blank translation": { ...pack, cards: [{ ...card, translation: "" }] },
  "long translation": { ...pack, cards: [{ ...card, translation: "b".repeat(201) }] },
  "null example": { ...pack, cards: [{ ...card, example: null }] },
  "long example": { ...pack, cards: [{ ...card, example: "a".repeat(301) }] },
  "orphan translation": { ...pack, cards: [{ ...card, exampleTranslation: "x" }] },
  "empty example translation": { ...pack, cards: [{ ...card, example: "x", exampleTranslation: "" }] },
  "long example translation": { ...pack, cards: [{ ...card, example: "x", exampleTranslation: "x".repeat(301) }] },
};

for (const [name, input] of Object.entries(invalid)) {
  test(`rejects ${name}`, () => expect(() => validatePack(input)).toThrow(InvalidPack));
}

function fixture() {
  const values = new Map<string, string>();
  const env = {
    PACKS: {
      async get(id: string) { return JSON.parse(values.get(id) ?? "null"); },
      async put(id: string, value: string) { values.set(id, value); },
      async delete(id: string) { values.delete(id); },
    },
    PACK_CREATES: { async limit({ key }: RateLimitOptions) { return { success: key !== "192.0.2.1" }; } },
    ASSETS: {
      async fetch(request: Request) {
        return new URL(request.url).pathname === "/" ? new Response("Home") : new Response("Missing", { status: 404 });
      },
    },
  };
  const client = testClient(app, env);
  const post = (body: BodyInit, headers: Record<string, string> = {}) =>
    client.api.packs.$post({}, { init: { body, headers: { "Content-Type": "application/json", ...headers } } });
  const get = (file: string) => client.p[":file"].$get({ param: { file } });
  const remove = (id: string, token: string) =>
    client.api.packs[":id"].$delete({ param: { id } }, { headers: { Authorization: `Bearer ${token}` } });
  return { values, client, env, post, get, remove };
}

test("preserves the original hex color through a shared link", async () => {
  const { post, get } = fixture();
  const input = { ...pack, color: "#Af02bE" };
  const created = await post(JSON.stringify(input));
  if (created.status !== 201) throw new Error("Expected a new pack");
  const { id } = await created.json();
  expect(await (await get(`${id}.json`)).json()).toEqual(input);
});

test("shares only validated fields, escapes metadata and text, and requires the original token", async () => {
  const { values, post, get, remove } = fixture();
  const input = {
    ...pack, title: '</title><script>"&', author: '"><img src=x>', reminders: ["08:30"],
    color: "mint", icon: "fork.knife",
    cards: [{ word: "<svg>", translation: "a & b", example: "x", exampleTranslation: "y" }],
  };
  const created = await post(JSON.stringify({ ...input, author: ` ${input.author} ` }), { "Content-Type": "application/json; charset=utf-8" });
  expect(created.status).toBe(201);
  if (created.status !== 201) throw new Error("Expected a new pack");
  const { id, url, deleteToken } = await created.json();
  expect(id).toMatch(/^[A-Za-z0-9]{10}$/);
  expect(url).toBe(`https://wordcache.app/p/${id}`);
  expect(deleteToken).toMatch(/^[\w-]{43}$/);
  const stored = values.get(id) ?? "";
  expect(stored).not.toContain(deleteToken);
  expect(JSON.parse(stored)).toEqual({
    pack: input, createdAt: expect.stringMatching(/^\d{4}-/),
    tokenHash: new Bun.CryptoHasher("sha256").update(deleteToken).digest("base64").replaceAll("+", "-").replaceAll("/", "_"),
  });

  const json = await get(`${id}.json`);
  expect(json.status).toBe(200);
  expect(json.headers.get("Content-Type")).toContain("application/json");
  expect(json.headers.get("Access-Control-Allow-Origin")).toBe("*");
  expect(json.headers.get("Cache-Control")).toBe("public, max-age=300");
  expect(await json.json()).toEqual(input);

  const page = await get(id);
  expect(page.status).toBe(200);
  expect(page.headers.get("X-Robots-Tag")).toBe("noindex");
  const markup = await page.text();
  expect(markup).toContain("<title>&lt;/title&gt;&lt;script&gt;&quot;&amp; · WordCache</title>");
  expect(markup).toContain('property="og:title" content="&lt;/title&gt;&lt;script&gt;&quot;&amp;"');
  expect(markup).toContain("1 word from &quot;&gt;&lt;img src=x&gt;");
  expect(markup).toContain("&lt;svg&gt;");
  expect(markup).toContain("a &amp; b");
  expect(markup).not.toContain("<script>");
  expect(markup).not.toContain(deleteToken);
  expect(markup).toContain(`property="og:image" content="${url}.png"`);
  expect(markup).toContain("German → English");
  expect(markup).toContain(`href="/p/${id}.wordpack"`);
  const attachment = await get(`${id}.wordpack`);
  expect(attachment.headers.get("Content-Disposition")).toContain("WordCache.wordpack");
  expect(await attachment.json()).toEqual(input);
  expect(markup).toContain("1 × a day");
  expect(markup).toContain(`href="wordcache://p/${id}"`);
  expect(markup).toContain("https://apps.apple.com/app/id6845969538");

  expect((await remove(id, "wrong")).status).toBe(403);
  expect((await remove(id, "")).status).toBe(403);
  expect((await remove(id, deleteToken)).status).toBe(204);
  expect(values.size).toBe(0);
  expect((await get(`${id}.png`)).status).toBe(404);
  expect((await get(`${id}.wordpack`)).status).toBe(404);
  expect((await remove(id, deleteToken)).status).toBe(404);
  expect((await get(id)).status).toBe(404);
  const gone = await get(`${id}.json`);
  expect(gone.status).toBe(404);
  expect(await gone.json()).toMatchObject({ error: "not_found" });
});

test("rejects malformed JSON, invalid UTF-8, invalid data, unsupported media and throttled IPs", async () => {
  const { post, values } = fixture();
  const input = JSON.stringify(pack);
  const failures = [
    [await post("{"), 400], [await post(new Uint8Array([0xff])), 400],
    [await post(JSON.stringify({ ...pack, extra: 1 })), 400],
    [await post(input, { "Content-Type": "text/plain" }), 415],
    [await post(input, { "CF-Connecting-IP": "192.0.2.1" }), 429],
  ] as const;
  for (const [response, status] of failures) {
    expect<number>(response.status).toBe(status);
    expect(await response.json()).toMatchObject({ error: expect.any(String), message: expect.any(String) });
  }
  expect(values.size).toBe(0);
  expect((await post(input, { "CF-Connecting-IP": "192.0.2.2" })).status).toBe(201);
});

test("enforces the UTF-8 byte cap before parsing, including chunked requests", async () => {
  const { post } = fixture();
  const input = JSON.stringify(pack);
  const limit = 256 * 1024;
  const exact = input + " ".repeat(limit - new TextEncoder().encode(input).length);
  expect((await post(exact)).status).toBe(201);
  expect((await post("{", { "Content-Length": String(limit + 1) })).status).toBe(413);
  expect((await post(exact + " ")).status).toBe(413);
  const stream = new ReadableStream({
    start(controller) {
      controller.enqueue(new Uint8Array(limit));
      controller.enqueue(new Uint8Array(1));
      controller.close();
    },
  });
  expect((await post(stream)).status).toBe(413);
});

test("links both app IDs and forwards unrelated paths to Astro", async () => {
  const { env, client } = fixture();
  const association = await client[".well-known"]["apple-app-site-association"].$get();
  expect(association.status).toBe(200);
  expect(association.headers.get("Content-Type")).toContain("application/json");
  expect(await association.json()).toEqual({
    applinks: { details: [{
      appIDs: ["MD55Y22MQS.com.ertembiyik.WordCache", "MD55Y22MQS.com.ertembiyik.dev.WordCache"],
      components: [{ "/": "/p/*" }],
    }] },
  });
  expect(await (await app.request("/", {}, env)).text()).toBe("Home");
  expect(await (await app.request("/other", {}, env)).text()).toBe("Missing");
});
