// Accessibility audit: runs axe-core's WCAG 2.x A/AA and 2.2 AA rules over the
// given pages at phone size, in the light and the dark scheme, signed in as the
// given user, and prints each rule that fails with the pages and elements.
//
//   npm install --prefix tmp/axe axe-core@4.10.2      # once
//   bin/rails server -p 3011                          # in another shell
//   NODE_PATH=tmp/axe/node_modules:$(npm root -g) node script/a11y_audit.js you@example.com secret / /lessons /review /weeks
//
// Needs Playwright with Chromium (`require('playwright')`) and a local user
// whose password you know. Prints nothing when every page passes. First run:
// #378 (dark-mode search highlight, unlabelled editor fields).
const { chromium } = require("playwright");
const fs = require("fs");

const axeSrc = fs.readFileSync(require.resolve("axe-core/axe.min.js"), "utf8");
const base = process.env.BASE_URL || "http://localhost:3011";
const [email, password, ...pages] = process.argv.slice(2);
if (!email || !password || pages.length === 0) {
  console.error("usage: node script/a11y_audit.js EMAIL PASSWORD PATH...");
  process.exit(2);
}

(async () => {
  const browser = await chromium.launch();
  const failures = {};
  for (const scheme of ["light", "dark"]) {
    const context = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: scheme });
    const page = await context.newPage();
    await page.goto(base + "/session/new");
    await page.fill("input[name=email_address]", email);
    await page.fill("input[name=password]", password);
    await Promise.all([page.waitForNavigation(), page.click("[type=submit]")]);
    for (const path of pages) {
      await page.goto(base + path);
      await page.addScriptTag({ content: axeSrc });
      const violations = await page.evaluate(async () =>
        (await axe.run(document, { runOnly: ["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa"] })).violations.map((v) => ({
          rule: `${v.id} [${v.impact}] ${v.help}`,
          nodes: v.nodes.slice(0, 4).map((n) => `${n.target.join(" ")} :: ${(n.failureSummary || "").split("\n")[1] || ""}`),
          count: v.nodes.length,
        })));
      for (const v of violations) (failures[v.rule] ||= []).push(`${scheme} ${path} (${v.count}): ${v.nodes.join(" | ")}`);
    }
    await context.close();
  }
  await browser.close();
  for (const [rule, where] of Object.entries(failures)) {
    console.log(`\n## ${rule}`);
    where.forEach((line) => console.log(`  ${line}`));
  }
  process.exitCode = Object.keys(failures).length ? 1 : 0;
})();
