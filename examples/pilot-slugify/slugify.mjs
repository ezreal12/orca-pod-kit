export function slugify(text, options) {
  if (typeof text !== "string") {
    throw new TypeError("slugify: input must be a string");
  }

  if (options !== undefined) {
    if (options === null || typeof options !== "object") {
      throw new TypeError("slugify: options must be an object");
    }
    const { maxLength } = options;
    if (maxLength !== undefined) {
      if (typeof maxLength !== "number") {
        throw new TypeError("slugify: maxLength must be a number");
      }
      if (
        !Number.isFinite(maxLength) ||
        !Number.isInteger(maxLength) ||
        maxLength < 0
      ) {
        throw new RangeError("slugify: maxLength must be a non-negative integer");
      }
      if (maxLength === 0) {
        return "";
      }
    }
  }

  const lowered = text.toLowerCase();
  const replaced = lowered.replace(/[^a-z0-9]+/g, "-");
  const slug = replaced.replace(/^-+|-+$/g, "");

  if (options !== undefined && options.maxLength !== undefined) {
    const { maxLength } = options;
    if (maxLength >= slug.length) {
      return slug;
    }
    return slug.slice(0, maxLength).replace(/-+$/, "");
  }

  return slug;
}
