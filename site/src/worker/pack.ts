export class InvalidPack extends Error {}

function object(value: unknown, keys: string[]): asserts value is Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new InvalidPack("Expected a JSON object.");
  }
  if (Object.keys(value).some((key) => !keys.includes(key))) {
    throw new InvalidPack("Remove unknown fields from the pack.");
  }
}

function text(value: unknown, field: string, maximum: number) {
  const trimmed = typeof value === "string" ? value.trim() : "";
  if (!trimmed || !trimmed.isWellFormed() || [...trimmed].length > maximum) {
    throw new InvalidPack(`The ${field} must be a string of 1 to ${maximum} characters.`);
  }
  return trimmed;
}

function language(value: unknown, field: string) {
  const tag = text(value, field, 35);
  if (/^[A-Za-z0-9-]{2,35}$/.test(tag)) {
    try {
      Intl.getCanonicalLocales(tag);
      return tag;
    } catch (error) {
      if (!(error instanceof RangeError)) throw error;
    }
  }
  throw new InvalidPack(`The ${field} field must be a BCP 47 language tag.`);
}

function reminder(value: unknown) {
  const time = text(value, "reminder", 5);
  if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(time)) {
    throw new InvalidPack("Use a 24-hour time in HH:mm format.");
  }
  return time;
}

function card(value: unknown) {
  object(value, ["word", "translation", "example", "exampleTranslation"]);
  if ("exampleTranslation" in value && !("example" in value)) {
    throw new InvalidPack("An example translation needs an example.");
  }
  return {
    word: text(value.word, "word", 200),
    translation: text(value.translation, "translation", 200),
    ...("example" in value && { example: text(value.example, "example", 300) }),
    ...("exampleTranslation" in value && { exampleTranslation: text(value.exampleTranslation, "example translation", 300) }),
  };
}

export function validatePack(value: unknown) {
  object(value, ["wordcache", "title", "author", "learn", "speak", "reminders", "cards"]);
  if (value.wordcache !== 1) throw new InvalidPack("Expected WordCache format version 1.");
  if ("reminders" in value && (!Array.isArray(value.reminders) || value.reminders.length > 2)) {
    throw new InvalidPack("Provide at most two reminders.");
  }
  if (!Array.isArray(value.cards) || value.cards.length < 1 || value.cards.length > 500) {
    throw new InvalidPack("Provide between 1 and 500 cards.");
  }
  return {
    wordcache: 1 as const,
    title: text(value.title, "title", 80),
    ...("author" in value && { author: text(value.author, "author", 60) }),
    learn: language(value.learn, "learn"),
    speak: language(value.speak, "speak"),
    ...(Array.isArray(value.reminders) && { reminders: value.reminders.map(reminder) }),
    cards: value.cards.map(card),
  };
}

export type Pack = ReturnType<typeof validatePack>;
