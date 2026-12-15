import { expect } from "@playwright/test";
import {
  PNG,
  editNoteForm,
  markDocument,
  newNoteForm,
  noteCard,
  sameDocument,
  test,
} from "../support/notes";

test("a note with an image can be created, edited and deleted", async ({ page, notes }) => {
  const title = notes.title("Buy milk");
  const newTitle = notes.title("Buy oat milk");
  await page.goto("/");
  await markDocument(page);

  const form = newNoteForm(page);
  await form.getByLabel("Title").fill(title);
  await form.getByLabel("Body").fill("2 liters");
  await form.getByLabel("Image", { exact: true }).setInputFiles(PNG);
  await form.getByRole("button", { name: "Add note" }).click();

  const card = noteCard(page, title);
  await expect(card).toContainText("2 liters");
  const image = card.getByRole("img", { name: `Image of ${title}` });
  await expect(image).toHaveJSProperty("naturalWidth", 1);
  await expect(form.getByLabel("Title")).toHaveValue("");
  await expect(form.getByLabel("Body")).toHaveValue("");

  await card.getByRole("link", { name: "Edit" }).click();
  const editForm = editNoteForm(page);
  await editForm.getByLabel("Title").fill(newTitle);
  await editForm.getByRole("button", { name: "Save" }).click();

  const editedCard = noteCard(page, newTitle);
  await expect(editedCard).toContainText("2 liters");
  await expect(editedCard.getByRole("img", { name: `Image of ${newTitle}` })).toHaveJSProperty("naturalWidth", 1);
  await expect(editForm).toHaveCount(0);
  await expect(card).toHaveCount(0);

  const editPath = await editedCard.getByRole("link", { name: "Edit" }).getAttribute("href");
  await editedCard.getByRole("button", { name: "Delete" }).click();

  await expect(editedCard).toHaveCount(0);
  await expect(sameDocument(page)).toBeAttached();

  const response = await page.goto(editPath!.replace(/\/edit$/, ""));
  expect(response!.status()).toBe(404);
  await expect(page.getByRole("heading", { name: "Note not found" })).toBeVisible();
});

test("another open tab follows a note being created, edited and deleted", async ({ context, page, notes }) => {
  const olderTitle = notes.title("Older note");
  const title = notes.title("Live note");
  const newTitle = notes.title("Live note renamed");
  await notes.seed(olderTitle);

  const watcher = await context.newPage();
  await page.goto("/");
  await watcher.goto("/");
  // A broadcast sent before the subscription is lost.
  await expect(watcher.locator("turbo-cable-stream-source")).toHaveAttribute("connected", "");
  await markDocument(watcher);

  const form = newNoteForm(page);
  await form.getByLabel("Title").fill(title);
  await form.getByRole("button", { name: "Add note" }).click();

  await expect(noteCard(watcher, title)).toBeVisible();
  // Other tests add notes too, so "at the top" is checked against an older one.
  const cards = watcher
    .getByRole("article")
    .getByRole("heading", { name: new RegExp(`^(${title}|${olderTitle})$`) });
  await expect(cards).toHaveText([title, olderTitle]);
  await expect(noteCard(page, title)).toHaveCount(1);

  await noteCard(page, title).getByRole("link", { name: "Edit" }).click();
  await editNoteForm(page).getByLabel("Title").fill(newTitle);
  await editNoteForm(page).getByRole("button", { name: "Save" }).click();

  await expect(noteCard(watcher, newTitle)).toBeVisible();
  await expect(noteCard(watcher, title)).toHaveCount(0);

  await noteCard(page, newTitle).getByRole("button", { name: "Delete" }).click();

  await expect(noteCard(watcher, newTitle)).toHaveCount(0);
  await expect(noteCard(watcher, olderTitle)).toBeVisible();
  await expect(sameDocument(watcher)).toBeAttached();
});

test("cancelling an edit shows the note as it was before", async ({ page, notes }) => {
  const title = notes.title("Keep me");
  await notes.seed(title, "Original body");
  await page.goto("/");
  const card = noteCard(page, title);
  const textBefore = await card.innerText();

  await card.getByRole("link", { name: "Edit" }).click();
  const editForm = editNoteForm(page);
  await editForm.getByLabel("Title").fill("Discarded title");
  await editForm.getByLabel("Body").fill("Discarded body");
  await editForm.getByRole("link", { name: "Cancel" }).click();

  await expect(editForm).toHaveCount(0);
  await expect(card).toHaveText(textBefore, { useInnerText: true });
});

test("the form previews the chosen image and warns about one over 5 MB", async ({ page }) => {
  const maxBytes = 5 * 1024 * 1024;
  const fileOfSize = (name: string, size: number) => ({
    name,
    mimeType: "image/png",
    buffer: Buffer.concat([PNG.buffer, Buffer.alloc(size - PNG.buffer.length)]),
  });

  await page.goto("/");
  // Controllers load after the page does; a file chosen earlier would go unnoticed.
  await page.waitForFunction(() =>
    (window as any).Stimulus?.controllers.some((c: any) => c.identifier === "notes--image-preview"),
  );

  const form = newNoteForm(page);
  const input = form.getByLabel("Image", { exact: true });
  const preview = form.getByRole("img", { name: "Preview of the chosen image" });
  const warning = form.getByRole("alert");
  await expect(preview).toBeHidden();
  await expect(warning).toBeHidden();

  await input.setInputFiles(PNG);
  await expect(preview).toHaveJSProperty("naturalWidth", 1);
  await expect(preview).toBeVisible();
  await expect(form.getByText(PNG.name)).toBeVisible();
  await expect(warning).toBeHidden();

  await input.setInputFiles(fileOfSize("too-large.png", maxBytes + 1));
  await expect(warning).toHaveText("This file is larger than 5 MB and will be rejected.");
  await expect(form.getByText("too-large.png")).toBeVisible();

  await input.setInputFiles(fileOfSize("at-the-limit.png", maxBytes));
  await expect(form.getByText("at-the-limit.png")).toBeVisible();
  await expect(warning).toBeHidden();

  await input.setInputFiles([]);
  await expect(preview).toBeHidden();
  await expect(warning).toBeHidden();
});
