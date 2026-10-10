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

test("slugify: maxLength=5 truncates to 'hello'", () => {
  assert.equal(slugify("Hello World", { maxLength: 5 }), "hello");
});

test("slugify: maxLength=6 strips trailing hyphen to 'hello'", () => {
  assert.equal(slugify("Hello World", { maxLength: 6 }), "hello");
});

test("slugify: maxLength=7 returns 'hello-w'", () => {
  assert.equal(slugify("Hello World", { maxLength: 7 }), "hello-w");
});

test("slugify: maxLength=100 returns full 'hello-world'", () => {
  assert.equal(slugify("Hello World", { maxLength: 100 }), "hello-world");
});

test("slugify: maxLength=11 returns full 'hello-world'", () => {
  assert.equal(slugify("Hello World", { maxLength: 11 }), "hello-world");
});

test("slugify: maxLength=0 returns empty string", () => {
  assert.equal(slugify("Hello World", { maxLength: 0 }), "");
});

test("slugify: maxLength=2 on 'a---b' returns 'a'", () => {
  assert.equal(slugify("a---b", { maxLength: 2 }), "a");
});

test("slugify: empty options and explicit undefined maxLength match baseline", () => {
  assert.equal(slugify("Hello World", {}), "hello-world");
  assert.equal(slugify("Hello World", { maxLength: undefined }), "hello-world");
});

test("slugify: invalid maxLength numbers throw RangeError", () => {
  assert.throws(() => slugify("Hello World", { maxLength: -1 }), RangeError);
  assert.throws(() => slugify("Hello World", { maxLength: 1.5 }), RangeError);
  assert.throws(() => slugify("Hello World", { maxLength: NaN }), RangeError);
  assert.throws(() => slugify("Hello World", { maxLength: Infinity }), RangeError);
});

test("slugify: non-number maxLength throws TypeError", () => {
  assert.throws(() => slugify("Hello World", { maxLength: "5" }), TypeError);
  assert.throws(() => slugify("Hello World", { maxLength: null }), TypeError);
});

test("slugify: non-object options throw TypeError", () => {
  assert.throws(() => slugify("Hello World", null), TypeError);
  assert.throws(() => slugify("Hello World", "x"), TypeError);
});

test("slugify: non-string text with options throws TypeError (text check first)", () => {
  assert.throws(() => slugify(123, { maxLength: 5 }), TypeError);
});
