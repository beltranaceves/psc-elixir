import { test, expect, type Browser, type BrowserContext, type Page } from '@playwright/test';
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';

const OUT = join(__dirname, '..', '..', '..', 'docs', 'report', 'screenshots');
const IDS = JSON.parse(process.env.REPORT_IDS || '{}') as Record<string, string>;

mkdirSync(OUT, { recursive: true });

async function login(page: Page, email: string, password: string) {
  await page.goto('/users/log-in');
  await page.locator('.phx-connected').first().waitFor({ timeout: 90_000 });
  const form = page.locator('#login_form_password');
  await form.locator('input[name="user[email]"]').fill(email);
  await form.locator('input[name="user[password]"]').fill(password);
  await expect(form.locator('input[name="user[email]"]')).toHaveValue(email);
  await form.getByRole('button', { name: 'Log in', exact: true }).click();
  await expect(page.getByRole('link', { name: 'Log out' })).toBeVisible({ timeout: 30_000 });
}

async function settle(page: Page) {
  await page.locator('.phx-connected').first().waitFor({ timeout: 90_000 });
  await page.waitForLoadState('networkidle', { timeout: 3000 }).catch(() => {});
  // Dismiss any flash so it does not cover the content.
  const close = page.locator('#flash-group').getByRole('button', { name: 'close' });
  for (const btn of await close.all()) {
    if (await btn.isVisible().catch(() => false)) await btn.click().catch(() => {});
  }
  await page.waitForTimeout(600);
}

async function shot(page: Page, name: string, fullPage = false) {
  await settle(page);
  await page.screenshot({ path: join(OUT, `${name}.png`), fullPage });
}

/**
 * Light theme, and a patient LiveView client. In dev every request goes
 * through the code reloader, which can make the websocket take longer to open
 * than LiveView's 2.5 s long-poll fallback; long-poll joins then time out and
 * the page reloads in a loop. Raising the fallback in the served app.js keeps
 * the client on the websocket. The app source is not changed.
 */
async function prepare(context: BrowserContext) {
  await context.addInitScript(() => localStorage.setItem('phx:theme', 'light'));
  await context.route('**/assets/js/app.js*', async (route) => {
    const response = await route.fetch();
    const body = (await response.text()).replace(
      /longPollFallbackMs:\s*2500/,
      'longPollFallbackMs: 60000',
    );
    await route.fulfill({ response, body });
  });
}

async function newUserPage(browser: Browser, email: string, password: string) {
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await prepare(context);
  const page = await context.newPage();
  await login(page, email, password);
  return page;
}

test('capture feature screenshots', async ({ page, browser }) => {
  expect(IDS.psc, 'REPORT_IDS must contain the seeded ids').toBeTruthy();
  test.setTimeout(900_000);
  await prepare(page.context());

  // --- Accounts -------------------------------------------------------------
  await page.goto('/users/log-in');
  await shot(page, '01-login');
  await login(page, 'e2e@example.com', 'e2e-password-123');

  // --- Library and creation -----------------------------------------------
  await page.goto('/canvas');
  await shot(page, '02-canvas-index');

  // --- PSC editor -----------------------------------------------------------
  const psc = `/canvas/${IDS.psc}`;
  await page.goto(`${psc}?tab=editor`);
  await expect(page.locator('#canvas-grid')).toBeVisible();
  await shot(page, '03-psc-editor', true);

  // Real-time collaboration: a second user opens the same canvas.
  const peer = await newUserPage(browser, 'e2e2@example.com', 'e2e2-password-123');
  await peer.goto(`${psc}?tab=editor`);
  await settle(peer);
  await page.waitForTimeout(1000);
  await shot(page, '04-psc-presence');
  const presence = page.locator('#active-users-tooltip');
  if (await presence.count()) {
    await presence.first().hover().catch(() => {});
    await page.waitForTimeout(400);
    await shot(page, '04b-psc-presence-tooltip');
  }

  // --- Notes ----------------------------------------------------------------
  await page.goto(`${psc}?tab=notes`);
  await shot(page, '05-notes-list');
  const firstNote = page.getByText('Interview findings').first();
  if (await firstNote.isVisible().catch(() => false)) {
    await firstNote.click();
    await shot(page, '06-note-editor', true);
  }

  // --- History / pivots -----------------------------------------------------
  await page.goto(`${psc}?tab=history`);
  await shot(page, '07-history-tree', true);
  const pivot = page.getByText('Shuttle alternative').first();
  if (await pivot.isVisible().catch(() => false)) {
    await pivot.click();
    await shot(page, '08-history-pivot-details', true);
  }

  // --- Analysis -------------------------------------------------------------
  await page.goto(`${psc}?tab=analysis`);
  await settle(page);
  const run = page.getByRole('button', { name: /run|analy[sz]e/i }).first();
  if (await run.isVisible().catch(() => false)) {
    await run.click();
    await page.waitForTimeout(2500);
  }
  await shot(page, '09-analysis', true);

  // --- Agent ----------------------------------------------------------------
  await page.goto(`${psc}?tab=agent`);
  await shot(page, '10-agent-chat');

  // --- Info -----------------------------------------------------------------
  await page.goto(`${psc}?tab=info`);
  await shot(page, '11-info', true);

  // --- Other layout modes -----------------------------------------------------
  await page.goto(`/canvas/${IDS.bento}?tab=editor`);
  await expect(page.locator('#canvas-bento')).toBeVisible();
  await shot(page, '12-bento-canvas');

  await page.goto(`/canvas/${IDS.image}?tab=editor`);
  await expect(page.locator('#canvas-image')).toBeVisible();
  await shot(page, '13-image-canvas');

  // --- Templates ------------------------------------------------------------
  await page.goto('/templates');
  await shot(page, '14-templates-index', true);

  await page.goto(`/templates/${IDS.template}`);
  await shot(page, '15-template-designer', true);

  await page.goto('/catalog');
  await shot(page, '16-catalog', true);

  // --- Settings and administration -----------------------------------------
  await page.goto('/users/settings');
  await shot(page, '17-settings', true);

  await page.goto('/admin');
  await shot(page, '18-admin-dashboard', true);

  await page.goto('/admin/api-keys');
  await shot(page, '19-admin-api-keys', true);

  await page.goto('/admin/templates');
  await shot(page, '20-admin-templates', true);

  await peer.context().close();
});
