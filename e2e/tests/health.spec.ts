import { expect, test } from "@playwright/test";

test("the application is up", async ({ request }) => {
  const response = await request.get("/up");
  expect(response.ok()).toBeTruthy();
});
