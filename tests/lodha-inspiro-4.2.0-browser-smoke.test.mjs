import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { setTimeout as delay } from 'node:timers/promises';
import { chromium } from 'playwright';

test('Lodha Inspiro 8.0.0 demo workspace browser smoke test', async () => {
  const port = 4173;
  const origin = `http://127.0.0.1:${port}`;
  const server = spawn('python3', ['-m', 'http.server', String(port), '--bind', '127.0.0.1'], {
    stdio: 'ignore'
  });
  let browser;

  try {
    let ready = false;
    for (let attempt = 0; attempt < 40; attempt += 1) {
      try {
        const response = await fetch(origin);
        ready = response.ok;
        if (ready) break;
      } catch {
        await delay(250);
      }
    }
    assert.equal(ready, true, 'local static server should start');

    browser = await chromium.launch({ headless: true, args: ['--no-sandbox'] });
    const context = await browser.newContext({ viewport: { width: 1440, height: 960 } });
    const page = await context.newPage();
    const pageErrors = [];
    page.on('pageerror', error => pageErrors.push(error.message));

    await page.goto(origin, { waitUntil: 'domcontentloaded', timeout: 60000 });
    await page.locator('#inspiro-splash:not(.hidden)').waitFor({ timeout: 30000 });
    const initialIntroStarted = Date.now();
    const splashBrand = await page.evaluate(() => ({
      logo: document.querySelector('#inspiro-splash .brand-mark img')?.getAttribute('src'),
      authLogo: document.querySelector('#auth-screen .brand-mark img')?.getAttribute('src'),
      brandText: document.querySelector('#inspiro-splash .brand-name')?.textContent?.replace(/\s+/g,' ').trim(),
      authFont: getComputedStyle(document.querySelector('#auth-screen .brand-name')).fontFamily,
      splashFont: getComputedStyle(document.querySelector('#inspiro-splash .brand-name')).fontFamily
    }));
    assert.equal(splashBrand.logo,splashBrand.authLogo,'loading screen must use the exact same brand image as the app');
    assert.equal(splashBrand.brandText,'Lodha Inspiro','loading screen must show Lodha Inspiro as its brand');
    assert.equal(splashBrand.splashFont,splashBrand.authFont,'loading screen must use the exact same brand font as the app');
    const labels=['LOADING UI','APPLYING SETTINGS','LOADING BACKEND','LOADING'];
    const currentLabel=await page.locator('#inspiro-splash-stage').innerText();
    const currentIndex=labels.indexOf(currentLabel);
    assert.ok(currentIndex>=0,'splash must display one of the requested loading stages');
    for(const stage of labels.slice(currentIndex+1)){
      await page.waitForFunction(expected=>document.querySelector('#inspiro-splash-stage')?.textContent===expected,stage,{timeout:6000});
    }
    await page.waitForFunction(() => document.querySelector('#inspiro-splash')?.classList.contains('hidden'), null, { timeout: 15000 });
    assert.ok(Date.now() - initialIntroStarted >= 10000, 'the first Lodha intro must run for at least ten seconds');
    await page.waitForFunction(() => {
      const screen = document.querySelector('#auth-screen');
      return screen && !screen.classList.contains('hidden') && !!screen.querySelector('.auth-card');
    });
    for (const viewport of [{ width: 360, height: 520 }, { width: 390, height: 740 }, { width: 1440, height: 900 }]) {
      await page.setViewportSize(viewport);
      const authLayout = await page.evaluate(() => {
        const screen = document.querySelector('#auth-screen');
        const card = screen.querySelector('.auth-card');
        const signIn = document.querySelector('#auth-submit');
        const google = document.querySelector('#google-signin');
        const screenRect = screen.getBoundingClientRect();
        const cardRect = card.getBoundingClientRect();
        const signInRect = signIn.getBoundingClientRect();
        const googleRect = google.getBoundingClientRect();
        return {
          screenLeft: screenRect.left,
          screenRight: screenRect.right,
          screenTop: screenRect.top,
          screenBottom: screenRect.bottom,
          screenScrollHeight: screen.scrollHeight,
          cardTop: cardRect.top,
          cardBottom: cardRect.bottom,
          cardLeft: cardRect.left,
          cardRight: cardRect.right,
          cardHeight: cardRect.height,
          signInBottom: signInRect.bottom,
          googleTop: googleRect.top,
          googleBottom: googleRect.bottom
        };
      });
      assert.ok(authLayout.cardTop >= authLayout.screenTop - 1, 'auth card must not be clipped above the scroll area at ' + viewport.width + 'x' + viewport.height + ': ' + JSON.stringify(authLayout));
      assert.ok(authLayout.cardLeft >= authLayout.screenLeft - 1 && authLayout.cardRight <= authLayout.screenRight + 1, 'auth card must fit the viewport width: ' + JSON.stringify(authLayout));
      assert.ok(authLayout.screenScrollHeight + 1 >= authLayout.cardHeight, 'auth screen must remain scrollable for the full login card: ' + JSON.stringify(authLayout));
      assert.ok(authLayout.googleTop >= authLayout.signInBottom - 1, 'Google sign-in must sit below the primary sign-in button: ' + JSON.stringify(authLayout));
      assert.ok(authLayout.googleBottom <= authLayout.cardBottom + 1, 'Google sign-in must remain inside the login card: ' + JSON.stringify(authLayout));
    }
    await page.setViewportSize({ width: 1440, height: 960 });

    await page.locator('#demo-enter').click();
    await page.locator('#inspiro-splash:not(.hidden)').waitFor({ timeout: 3000 });
    const loginIntroStarted = Date.now();
    await page.waitForFunction(() => document.querySelector('#inspiro-splash')?.classList.contains('hidden'), null, { timeout: 15000 });
    assert.ok(Date.now() - loginIntroStarted >= 10000, 'sign-in transition must run for at least ten seconds');
    await page.locator('#app-shell:not(.hidden)').waitFor({ timeout: 15000 });
    await page.waitForTimeout(1200);
    const initialPageState = await page.evaluate(() => ({
      shellClass: document.querySelector('#app-shell')?.className,
      contentText: document.querySelector('#page-content')?.innerText,
      contentHtml: document.querySelector('#page-content')?.innerHTML?.slice(0,2400),
      authClass: document.querySelector('#auth-screen')?.className,
      splashClass: document.querySelector('#inspiro-splash')?.className
    }));
    const initialHeading = await page.locator('#page-content h1').textContent().catch(() => '');
    assert.equal(initialHeading, 'Overview', 'initial demo page should render: ' + JSON.stringify(initialPageState) + ' | browser errors: ' + JSON.stringify(pageErrors));

    assert.equal(await page.locator('#environment-tag').innerText(), 'v8.0.0');
    await page.evaluate(() => document.body.classList.add('performance-lite'));
    await page.mouse.move(620,420);
    await page.waitForFunction(() => document.querySelector('#liquid-cursor')?.classList.contains('visible'));
    const cursorDisplay=await page.locator('#liquid-cursor').evaluate(node=>getComputedStyle(node).display);
    assert.notEqual(cursorDisplay,'none','cursor follower must remain available in low-power mode');
    await page.evaluate(() => document.body.classList.remove('performance-lite'));

    // Verify the shared notification centre can read, mark and clear demo notifications.
    await page.evaluate(() => window.InspiroNotify('8.0.0 QA notification', 'Notification centre browser test.', '8.0.0-qa-notification'));
    await page.locator('#notification-center-open').click();
    await page.getByText('8.0.0 QA notification', { exact: true }).waitFor();
    await page.locator('[data-action="mark-all-notifications-read"]').click();
    await page.waitForFunction(() => document.querySelector('.in-notification-row')?.classList.contains('is-read'));
    await page.locator('[data-action="clear-notification-history"]').click();
    await page.locator('#notification-center-open').click();
    await page.locator('.in-notification-empty strong').getByText('You are all caught up', { exact: true }).waitFor();
    await page.getByRole('button', { name: 'Done' }).click();

    // Verify the alarm workspace renders a moving analogue clock and local digital time.
    await page.locator('.nav-item[data-page="alarms"]').click();
    await page.locator('.clock-face').waitFor();
    await page.waitForFunction(() => {
      const value = document.querySelector('#in-clock-digital')?.textContent || '';
      return value && value !== '--:--:--';
    });
    assert.ok((await page.locator('#in-clock-date').innerText()).length > 0, 'alarm clock should show the local date');

    const pages = [
      ['overview', 'Overview'],
      ['ai-tools', 'AI study tools'],
      ['notebooks', 'Notebooks'],
      ['classwork', 'Classrooms'],
      ['tasks', 'Inspiro Tasks'],
      ['files', 'Files'],
      ['calendar', 'Inspiro Calendar'],
      ['messages', 'Messages'],
      ['mail', 'School Mail'],
      ['announcements', 'Announcements'],
      ['planner', 'Planner & reminders'],
      ['alarms', 'Alarms'],
      ['family', 'Parent overview'],
      ['settings', 'Settings']
    ];

    for (const [pageId, expectedHeading] of pages) {
      await page.locator(`.nav-item[data-page="${pageId}"]`).click();
      await page.waitForFunction(() => {
        const root = document.querySelector('#page-content');
        return root && !root.querySelector('.page-loading') && !!root.querySelector('h1');
      }, null, { timeout: 15000 });
      const actualHeading = await page.locator('#page-content h1').innerText();
      assert.equal(actualHeading, expectedHeading, `the ${pageId} page should render`);
    }

    // Audit every main workspace page at phone, tablet, laptop and desktop widths.
    const auditWidths = [360, 390, 768, 1024, 1440];
    for (const [pageId] of pages) {
      await page.setViewportSize({ width: 1440, height: 900 });
      await page.locator('.nav-item[data-page="' + pageId + '"]').click();
      await page.waitForFunction(() => {
        const root = document.querySelector('#page-content');
        return root && !root.querySelector('.page-loading') && !!root.querySelector('h1');
      }, null, { timeout: 15000 });
      for (const width of auditWidths) {
        await page.setViewportSize({ width, height: 900 });
        const audit = await page.evaluate(() => {
          const root = document.querySelector('#page-content');
          const viewportWidth = document.documentElement.clientWidth;
          const rootRect = root.getBoundingClientRect();
          const buttons = [...(root.querySelectorAll('button') || [])]
            .filter(button => button.getClientRects().length > 0)
            .filter(button => {
              let node = button.parentElement;
              while (node && node !== root) {
                const style = getComputedStyle(node);
                if (node.scrollWidth > node.clientWidth + 1 && /(auto|scroll)/.test(style.overflowX)) return false;
                node = node.parentElement;
              }
              return true;
            })
            .map(button => { const rect = button.getBoundingClientRect(); return { left: rect.left, right: rect.right, text: button.innerText }; });
          const overflowNodes = [...root.querySelectorAll('*')]
            .filter(el => el.getClientRects().length > 0 && el.scrollWidth > el.clientWidth + 1)
            .map(el => {
              const rect = el.getBoundingClientRect();
              const style = getComputedStyle(el);
              return { tag: el.tagName, id: el.id, className: String(el.className || '').slice(0, 90), clientWidth: el.clientWidth, scrollWidth: el.scrollWidth, rectWidth: Math.round(rect.width), rectRight: Math.round(rect.right), overflowX: style.overflowX, whiteSpace: style.whiteSpace };
            })
            .sort((a, b) => (b.scrollWidth - b.clientWidth) - (a.scrollWidth - a.clientWidth))
            .slice(0, 12);
          const wideRects = [...root.querySelectorAll('*')]
            .filter(el => el.getClientRects().length > 0)
            .map(el => {
              const rect = el.getBoundingClientRect();
              const style = getComputedStyle(el);
              return { tag: el.tagName, id: el.id, className: String(el.className || '').slice(0, 90), left: Math.round(rect.left), right: Math.round(rect.right), width: Math.round(rect.width), minWidth: style.minWidth, whiteSpace: style.whiteSpace };
            })
            .filter(item => item.right > rootRect.right + 2 || item.left < rootRect.left - 2 || item.width > rootRect.width + 2)
            .sort((a, b) => b.right - a.right)
            .slice(0, 16);
          const badFeaturePanelChildren = [...root.querySelectorAll('.feature-form-panel')].flatMap(panel => {
            const panelRect = panel.getBoundingClientRect();
            return [...panel.children]
              .filter(child => !child.matches('.panel-header,.feature-form,.panel-body,.feature-list'))
              .filter(child => child.getClientRects().length > 0)
              .map(child => ({ tag: child.tagName, className: child.className, left: child.getBoundingClientRect().left, right: child.getBoundingClientRect().right, panelLeft: panelRect.left, panelRight: panelRect.right }))
              .filter(item => item.left < item.panelLeft + 6 || item.right > item.panelRight - 6);
          });
          const overlappingElements=[];
          const pairSelectors=['.page-heading','.grid','.form-row','.feature-list-row','.conversation-view-head','.message-composer','.conversation-list'];
          for(const selector of pairSelectors){
            root.querySelectorAll(selector).forEach(parent=>{
              const children=[...parent.children].filter(child=>child.getClientRects().length>0);
              for(let i=0;i<children.length;i++)for(let j=i+1;j<children.length;j++){
                const a=children[i].getBoundingClientRect(),b=children[j].getBoundingClientRect();
                const overlapW=Math.min(a.right,b.right)-Math.max(a.left,b.left);
                const overlapH=Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top);
                if(overlapW>2&&overlapH>2)overlappingElements.push({selector,left:children[i].className||children[i].tagName,right:children[j].className||children[j].tagName,overlapW:Math.round(overlapW),overlapH:Math.round(overlapH)});
              }
            });
          }
          return { viewportWidth, documentWidth: document.documentElement.scrollWidth, rootWidth: rootRect.width, rootScrollWidth: root.scrollWidth, rootClientWidth: root.clientWidth, overflowNodes, wideRects, overlappingElements, overflowingButtons: buttons.filter(button => button.left < rootRect.left - 1 || button.right > viewportWidth + 1), badFeaturePanelChildren };
        });
        assert.ok(audit.documentWidth <= audit.viewportWidth + 1, pageId + ' document overflows at ' + width + 'px: ' + JSON.stringify(audit));
        assert.ok(audit.rootScrollWidth <= audit.rootClientWidth + 1, pageId + ' content overflows at ' + width + 'px: ' + JSON.stringify(audit));
        assert.deepEqual(audit.overflowingButtons, [], pageId + ' has clipped buttons at ' + width + 'px: ' + JSON.stringify(audit.overflowingButtons));
        assert.deepEqual(audit.badFeaturePanelChildren, [], pageId + ' has unpadded panel content at ' + width + 'px: ' + JSON.stringify(audit.badFeaturePanelChildren));
        assert.deepEqual(audit.overlappingElements, [], pageId + ' has overlapping layout children at ' + width + 'px: ' + JSON.stringify(audit.overlappingElements));
      }
    }
    await page.setViewportSize({ width: 1440, height: 960 });
    // Student and demo workspaces must not expose the School admin navigation item.
    assert.equal(await page.locator('.nav-item[data-page="admin"]').isVisible(), false);
    assert.equal(await page.getByText('Manage school access', { exact: true }).count(), 0);

    // Create a notebook and verify it persists in the isolated demo browser.
    await page.locator('.nav-item[data-page="notebooks"]').click();
    await page.locator('[data-action="create-notebook"]').click();
    await page.locator('#new-notebook-title').fill('4.2.0 Browser QA Notebook');
    await page.locator('#new-notebook-summary').fill('Created by the automated browser test.');
    await page.locator('button[form="create-notebook-form"]').click();
    await page.getByText('4.2.0 Browser QA Notebook', { exact: true }).waitFor();

    // Create a task and verify the task workspace saves it in demo mode.
    await page.locator('.nav-item[data-page="tasks"]').click();
    await page.locator('[data-view="all"]').click();
    await page.locator('[data-new-task]').first().click();
    await page.locator('[data-task-form] [name="title"]').fill('8.0.0 Tasks browser check');
    await page.locator('[data-task-form] button[type="submit"]').click();
    await page.getByText('8.0.0 Tasks browser check', { exact: true }).waitFor();

    // Create a folder in the local File Manager.
    await page.locator('.nav-item[data-page="files"]').click();
    await page.locator('[data-action="create-folder"]').click();
    await page.locator('#folder-name').fill('4.2.0 QA Folder');
    await page.locator('button[form="create-folder-form"]').click();
    await page.getByText('4.2.0 QA Folder', { exact: true }).waitFor();

    // Submit a seeded demo assignment.
    await page.locator('.nav-item[data-page="classwork"]').click();
    await page.locator('[data-action="submit-assignment"]').first().click();
    await page.locator('#assignment-response').fill('Automated 4.2.0 classwork smoke-test response.');
    await page.locator('button[form="submit-assignment-form"]').click();
    await page.getByText('SUBMITTED', { exact: true }).waitFor();

    // Create a demo chat.
    await page.locator('.nav-item[data-page="messages"]').click();
    await page.locator('[data-action="create-chat"]').first().click();
    await page.locator('#chat-name').fill('4.2.0 QA Chat');
    await page.locator('#chat-type').selectOption('classmate');
    await page.locator('button[form="create-chat-form"]').click();
    await page.getByText('4.2.0 QA Chat', { exact: true }).first().waitFor();

    // Save a draft without sending mail to a real recipient.
    await page.locator('.nav-item[data-page="mail"]').click();
    await page.locator('[data-action="compose-mail"]').click();
    await page.locator('#mail-to').fill('admin@lws.com');
    await page.locator('#mail-subject').fill('4.2.0 QA draft');
    await page.locator('#mail-editor').fill('Automated demo-only draft.');
    await page.locator('[data-action="save-mail-draft"]').click();
    await page.getByText('4.2.0 QA draft', { exact: true }).waitFor();

    // Check the mobile navigation opens and closes at a phone-sized viewport.
    await page.setViewportSize({ width: 390, height: 844 });
    await page.locator('#mobile-menu').click();
    await page.locator('#sidebar.mobile-open').waitFor();
    await page.locator('#mobile-scrim').click({ force: true });
    await page.waitForFunction(() => !document.querySelector('#sidebar')?.classList.contains('mobile-open'));

    // Select the page at desktop width, then measure layout at each breakpoint.
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.locator('.nav-item[data-page="classwork"]').click();
    // Explicitly check page overflow and clipped buttons on common device widths.
    await page.locator('#page-content .page-heading h1').waitFor();
    for (const width of [360, 390, 768, 1024, 1440]) {
      await page.setViewportSize({ width, height: 900 });
      const layout = await page.evaluate(() => {
        const root = document.querySelector('#page-content');
        const viewportWidth = document.documentElement.clientWidth;
        const buttons = [...(root?.querySelectorAll('button') || [])]
          .filter(button => button.getClientRects().length > 0)
          .map(button => { const rect = button.getBoundingClientRect(); return { left: rect.left, right: rect.right, label: button.innerText }; });
        return { viewportWidth, documentWidth: document.documentElement.scrollWidth, contentWidth: root?.clientWidth || 0, contentScrollWidth: root?.scrollWidth || 0, overflowingButtons: buttons.filter(button => button.left < -1 || button.right > viewportWidth + 1) };
      });
      assert.ok(layout.documentWidth <= layout.viewportWidth + 1, 'document overflow at ' + width + 'px: ' + JSON.stringify(layout));
      assert.ok(layout.contentScrollWidth <= layout.contentWidth + 1, 'page overflow at ' + width + 'px: ' + JSON.stringify(layout));
      assert.deepEqual(layout.overflowingButtons, [], 'button overflow at ' + width + 'px: ' + JSON.stringify(layout.overflowingButtons));
    }
    // Sign-out also uses the branded eight-second transition.
    await page.locator('.nav-item[data-page="settings"]').click();
    await page.locator('[data-action="sign-out"]').click();
    await page.locator('#inspiro-splash:not(.hidden)').waitFor({ timeout: 3000 });
    const logoutIntroStarted = Date.now();
    await page.waitForFunction(() => document.querySelector('#inspiro-splash')?.classList.contains('hidden'), null, { timeout: 15000 });
    assert.ok(Date.now() - logoutIntroStarted >= 10000, 'sign-out transition must run for at least ten seconds');
    await page.locator('#auth-screen:not(.hidden)').waitFor();

    assert.deepEqual(pageErrors, [], 'browser pages should not throw uncaught JavaScript errors');
    await context.close();
  } finally {
    if (browser) await browser.close();
    server.kill('SIGTERM');
  }
});
