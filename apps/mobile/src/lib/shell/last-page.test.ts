import { expect, it } from "vitest";
import { forgetLastPage, readLastPage, rememberLastPage } from "./last-page";

const HOUR = 60 * 60 * 1000;

function storage() {
  const values = new Map<string, string>();
  return {
    getString: (key: string) => values.get(key),
    set: (key: string, value: string) => void values.set(key, value),
    remove: (key: string) => void values.delete(key),
  };
}

it("restores a recent page, per profile", () => {
  const store = storage();
  rememberLastPage(store, "a", "/threads/thr_1?initialPrompt=secret#x", 1000);
  expect(readLastPage(store, "a", 1000 + HOUR)).toBe("/threads/thr_1");
  expect(readLastPage(store, "b", 1000 + HOUR)).toBeNull();
  forgetLastPage(store, "a");
  expect(readLastPage(store, "a", 1000 + HOUR)).toBeNull();
});

it("drops an old page, a future page and damaged data", () => {
  const store = storage();
  rememberLastPage(store, "a", "/threads/thr_1", 1000);
  expect(readLastPage(store, "a", 1000 + 9 * HOUR)).toBeNull();
  expect(store.getString("shell.last-page.a")).toBeUndefined();
  rememberLastPage(store, "a", "/threads/thr_1", 1000);
  expect(readLastPage(store, "a", 0)).toBeNull();
  store.set("shell.last-page.a", "https://elsewhere.example");
  expect(readLastPage(store, "a", 1000)).toBeNull();
});
