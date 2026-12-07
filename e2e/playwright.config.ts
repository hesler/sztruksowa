import { defineConfig, devices } from "@playwright/test";
import { E2E_ENV } from "./support/env";

const PORT = 3101;

export default defineConfig({
  testDir: "./tests",
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  reporter: [["list"], ["html", { open: "never" }]],
  use: {
    baseURL: `http://127.0.0.1:${PORT}`,
    trace: "on-first-retry",
  },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
  // Rails test server.
  webServer: {
    // db:test:prepare creates the E2E database or empties it. The built CSS is
    // not in git and `rails server` does not build it.
    command: `bin/rails db:test:prepare tailwindcss:build && bin/rails server -b 127.0.0.1 -p ${PORT}`,
    cwd: "..",
    env: E2E_ENV,
    url: `http://127.0.0.1:${PORT}/up`,
    reuseExistingServer: !process.env.CI,
    timeout: 120_000,
  },
});
