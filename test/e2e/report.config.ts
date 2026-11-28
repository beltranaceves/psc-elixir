import { defineConfig, devices } from '@playwright/test';

/**
 * Captures the feature-report screenshots (docs/report/screenshots).
 * Not part of the test suite. Needs the E2E server on 4001 and the demo data
 * from scripts/report_demo_seed.exs; pass its JSON output as REPORT_IDS.
 *
 *   npx.cmd playwright test -c report.config.ts
 */
export default defineConfig({
  testDir: './report',
  workers: 1,
  retries: 0,
  timeout: 180_000,
  reporter: [['list']],
  use: {
    ...devices['Desktop Chrome'],
    baseURL: 'http://localhost:4001',
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 1,
    colorScheme: 'light',
  },
});
