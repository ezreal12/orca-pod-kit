import { test } from "node:test";
import assert from "node:assert/strict";
import { slugify } from "./slugify.mjs";

test("slugify converts 'Hello World' to 'hello-world'", () => {
  assert.equal(slugify("Hello World"), "hello-world");
});

test("slugify converts '  Foo___Bar!! ' to 'foo-bar'", () => {
  assert.equal(slugify("  Foo___Bar!! "), "foo-bar");
});

test("slugify returns empty string for empty input", () => {
  assert.equal(slugify(""), "");
});

test("slugify returns empty string for '---'", () => {
  assert.equal(slugify("---"), "");
});

test("slugify throws TypeError on non-string input (number 123)", () => {
  assert.throws(() => slugify(123), TypeError);
});
