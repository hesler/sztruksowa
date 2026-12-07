import { defineConfig, devices } from "@playwright/test";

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
  // Rails test server. Prepare the test database first: RAILS_ENV=test bin/rails db:prepare
  webServer: {
    // The built CSS is not in git and `rails server` does not build it.
    command: `bin/rails tailwindcss:build && bin/rails server -b 127.0.0.1 -p ${PORT}`,
    cwd: "..",
    // E2E_SERVER makes Action Cable deliver broadcasts (config/cable.yml).
    env: { RAILS_ENV: "test", E2E_SERVER: "1" },
    url: `http://127.0.0.1:${PORT}/up`,
    reuseExistingServer: !process.env.CI,
    timeout: 120_000,
  },
});
