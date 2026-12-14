import { Hono } from "hono";
import { timingSafeEqual } from "hono/utils/buffer";
import { encodeBase64Url } from "hono/utils/encode";
import { InvalidPack, validatePack, type Pack } from "./pack";
import { packPage } from "./page";

const maxBytes = 256 * 1024;
const missing = { error: "not_found", message: "This pack was not found." };
const tooLarge = { error: "too_large", message: "The pack must be at most 256 KB." };

type StoredPack = { pack: Pack; tokenHash: string; createdAt: string };

function randomID() {
  let id = "";
  while (id.length < 10) {
    id += encodeBase64Url(crypto.getRandomValues(new Uint8Array(12)).buffer).replace(/[-_]/g, "");
  }
  return id.slice(0, 10);
}

async function tokenHash(token: string) {
  return encodeBase64Url(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token)));
}

async function readPack(request: Request) {
  if (Number(request.headers.get("Content-Length")) > maxBytes) return null;
  if (!request.body) throw new InvalidPack("Provide a pack as JSON.");

  const bytes = new Uint8Array(maxBytes);
  const reader = request.body.getReader();
  let size = 0;
  while (true) {
    const { value, done } = await reader.read();
    if (done) break;
    if (size + value.byteLength > maxBytes) {
      await reader.cancel();
      return null;
    }
    bytes.set(value, size);
    size += value.byteLength;
  }

  let data: unknown;
  try {
    const source = new TextDecoder("utf-8", { fatal: true }).decode(bytes.subarray(0, size));
    data = JSON.parse(source);
  } catch {
    throw new InvalidPack("Provide valid UTF-8 JSON.");
  }
  return validatePack(data);
}

function findPack(env: Env, id: string) {
  return /^[0-9A-Za-z]{10}$/.test(id) ? env.PACKS.get<StoredPack>(id, "json") : null;
}

const app = new Hono<{ Bindings: Env }>();

app.onError((error, c) => {
  if (error instanceof InvalidPack) return c.json({ error: "invalid", message: error.message }, 400);
  return c.json({ error: "internal", message: "The request could not be completed." }, 500);
});
app.notFound((c) => c.env.ASSETS.fetch(c.req.raw));

export default app
  .post("/api/packs", async (c) => {
    const key = c.req.header("CF-Connecting-IP") ?? "local";
    const { success } = await c.env.PACK_CREATES.limit({ key });
    if (!success) return c.json({ error: "rate_limited", message: "Try again in a minute." }, 429);
    const type = c.req.header("Content-Type")?.split(";")[0]?.trim().toLowerCase();
    if (type !== "application/json") {
      return c.json({ error: "unsupported_media_type", message: "Use application/json." }, 415);
    }
    const pack = await readPack(c.req.raw);
    if (!pack) return c.json(tooLarge, 413);

    const id = randomID();
    const deleteToken = encodeBase64Url(crypto.getRandomValues(new Uint8Array(32)).buffer).replace(/=+$/, "");
    const stored: StoredPack = { pack, tokenHash: await tokenHash(deleteToken), createdAt: new Date().toISOString() };
    await c.env.PACKS.put(id, JSON.stringify(stored));
    c.header("Cache-Control", "no-store");
    return c.json({ id, url: `https://wordcache.app/p/${id}`, deleteToken }, 201);
  })
  .get("/p/:file", async (c) => {
    const file = c.req.param("file");
    const [id = "", extension] = file.split(".");
    if (file !== id && ![".json", ".png", ".wordpack"].includes(file.slice(id.length))) return c.notFound();
    const stored = await findPack(c.env, id);
    if (extension === "png") {
      if (!stored) return c.json(missing, 404);
      const { image } = await import("./image");
      return c.body(await image(stored.pack), 200, {
        "Content-Type": "image/png", "Cache-Control": "public, max-age=300", "X-Robots-Tag": "noindex",
      });
    }
    if (extension === "json" || extension === "wordpack") {
      if (extension === "wordpack" && stored) c.header("Content-Disposition", 'attachment; filename="WordCache.wordpack"');
      c.header("Access-Control-Allow-Origin", "*");
      if (!stored) return c.json(missing, 404);
      c.header("Cache-Control", "public, max-age=300");
      return c.json(stored.pack);
    }
    if (!stored) return c.notFound();
    c.header("X-Robots-Tag", "noindex");
    c.header("Referrer-Policy", "no-referrer");
    return c.html(packPage(id, stored.pack));
  })
  .delete("/api/packs/:id", async (c) => {
    const id = c.req.param("id");
    const stored = await findPack(c.env, id);
    if (!stored) return c.json(missing, 404);
    const token = c.req.header("Authorization")?.match(/^Bearer ([\w-]+)$/i)?.[1];
    if (!token || !(await timingSafeEqual(await tokenHash(token), stored.tokenHash))) {
      return c.json({ error: "forbidden", message: "A valid delete token is required." }, 403);
    }
    await c.env.PACKS.delete(id);
    return c.body(null, 204);
  })
  .get("/.well-known/apple-app-site-association", (c) => c.json({
    applinks: {
      details: [{
        appIDs: ["MD55Y22MQS.com.ertembiyik.WordCache", "MD55Y22MQS.com.ertembiyik.dev.WordCache"],
        components: [{ "/": "/p/*" }],
      }],
    },
  }));
