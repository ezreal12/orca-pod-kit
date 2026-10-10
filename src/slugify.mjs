export function slugify(text) {
  if (typeof text !== "string") {
    throw new TypeError("slugify: input must be a string");
  }
  const lowered = text.toLowerCase();
  const replaced = lowered.replace(/[^a-z0-9]+/g, "-");
  return replaced.replace(/^-+|-+$/g, "");
}
