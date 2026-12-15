import { execFile } from "node:child_process";
import { randomUUID } from "node:crypto";
import path from "node:path";
import { promisify } from "node:util";
import { test as base, type Locator, type Page } from "@playwright/test";
import { E2E_ENV } from "./env";

const APP_ROOT = path.resolve(__dirname, "../..");

// Values go in as ARGV, never into the Ruby source.
async function runner(script: string, ...args: string[]) {
  await promisify(execFile)("bin/rails", ["runner", script, ...args], {
    cwd: APP_ROOT,
    env: { ...process.env, ...E2E_ENV },
  });
}

type NoteData = {
  // A title no other test uses. Notes with this title are deleted after the test.
  title(label: string): string;
  // Stores a note directly. Call it before opening the page: it is not broadcast.
  seed(title: string, body?: string): Promise<void>;
};

export const test = base.extend<{ notes: NoteData }>({
  notes: async ({}, use) => {
    const titles: string[] = [];

    await use({
      title(label) {
        const title = `${label} ${randomUUID().slice(0, 8)}`;
        titles.push(title);
        return title;
      },
      seed: (title, body = "") =>
        runner("Notes::NoteRecord.create!(title: ARGV[0], body: ARGV[1])", title, body),
    });

    if (titles.length > 0) {
      await runner(
        "Notes::NoteRecord.where(title: ARGV).find_each { |note| note.image.purge; note.destroy! }",
        ...titles,
      );
    }
  },
});

export const noteCard = (page: Page, title: string): Locator =>
  page.getByRole("article").filter({ has: page.getByRole("heading", { name: title, exact: true }) });

// The forms have no accessible name, so each is told apart by its submit button.
const formWith = (page: Page, button: string): Locator =>
  page.locator("form").filter({ has: page.getByRole("button", { name: button, exact: true }) });

export const newNoteForm = (page: Page) => formWith(page, "Add note");
export const editNoteForm = (page: Page) => formWith(page, "Save");

export const PNG = {
  name: "pixel.png",
  mimeType: "image/png",
  buffer: Buffer.from(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpOIQAAAABJRU5ErkJggg==",
    "base64",
  ),
};

// Marks the document, so a test can tell that it was never loaded again.
export const markDocument = (page: Page) =>
  page.evaluate(() => void document.documentElement.setAttribute("data-e2e-same-document", ""));

export const sameDocument = (page: Page) => page.locator("html[data-e2e-same-document]");
