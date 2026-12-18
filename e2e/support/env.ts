// Environment of every Rails process the E2E tests start. E2E_SERVER gives it the
// E2E database (config/database.yml) and an Action Cable adapter that delivers
// broadcasts (config/cable.yml).
export const E2E_ENV = { RAILS_ENV: "test", E2E_SERVER: "1" };
