// Accessibility audit: runs axe-core's WCAG 2.0 to 2.2 A/AA rules and its best
// practices over the given pages at phone size, in the light and the dark
// scheme, signed in as the given user (or signed out with "-"), and prints each
// rule that fails with the pages and elements. CI runs it on every pull request
// (the `accessibility` job in .github/workflows/ci.yml, #406).
//
//   npm install --prefix tmp/axe axe-core@4.10.2      # once
//   bin/rails server -p 3011                          # in another shell
//   NODE_PATH=tmp/axe/node_modules:$(npm root -g) node script/a11y_audit.js you@example.com secret / /lessons /review /weeks
//   NODE_PATH=... node script/a11y_audit.js - - /session/new /offline   # signed out
//
// Exits 1 when any rule fails whose impact is in A11Y_FAIL_ON (a comma list of
// minor, moderate, serious, critical; every impact when unset). CI sets
// serious,critical and lists the rest in the log. A page that doesn't load,
// or that redirects anywhere else (back to sign in, say), fails the run too, so
// a broken sign-in can't pass by checking some other page.
//
// Needs Playwright (`require('playwright')`); PW_CHANNEL=chrome uses the
// installed Google Chrome instead of Playwright's Chromium. First run: #378.
const { chromium } = require("playwright");
const fs = require("fs");

const axeSrc = fs.readFileSync(require.resolve("axe-core/axe.min.js"), "utf8");
const base = process.env.BASE_URL || "http://localhost:3011";
const IMPACTS = ["minor", "moderate", "serious", "critical"];
const failOn = (process.env.A11Y_FAIL_ON || IMPACTS.join(",")).split(",").map((s) => s.trim()).filter(Boolean);
const unknown = failOn.filter((impact) => !IMPACTS.includes(impact));
if (unknown.length) {
  console.error(`A11Y_FAIL_ON has unknown impact(s): ${unknown.join(", ")}. Use ${IMPACTS.join(", ")}.`);
  process.exit(2);
}
const TAGS = ["wcag2a", "wcag2aa", "wcag21a", "wcag21aa", "wcag22aa", "best-practice"];
const [email, password, ...pages] = process.argv.slice(2);
if (!email || !password || pages.length === 0) {
  console.error("usage: node script/a11y_audit.js EMAIL PASSWORD PATH...   (EMAIL and PASSWORD '-' to stay signed out)");
  process.exit(2);
}
const signedIn = email !== "-";

(async () => {
  const browser = await chromium.launch(process.env.PW_CHANNEL ? { channel: process.env.PW_CHANNEL } : {});
  const failures = {};
  const broken = [];
  let checked = 0;
  for (const scheme of ["light", "dark"]) {
    // bypassCSP lets the injected axe script run once the CSP is enforced (#367);
    // no service worker, so every page comes from the app, not a cache.
    const context = await browser.newContext({ viewport: { width: 390, height: 844 }, colorScheme: scheme,
                                               bypassCSP: true, serviceWorkers: "block" });
    const page = await context.newPage();
    if (signedIn) {
      await page.goto(base + "/session/new");
      await page.fill("input[name=email_address]", email);
      await page.fill("input[name=password]", password);
      await Promise.all([page.waitForNavigation(), page.click("[type=submit]")]);
      if (new URL(page.url()).pathname === "/session/new") {
        console.error(`Could not sign in as ${email}.`);
        process.exit(1);
      }
    }
    for (const path of pages) {
      const response = await page.goto(base + path);
      const landed = new URL(page.url()).pathname;
      // A redirect anywhere else (sign-in, Today, an approval page) means the
      // page asked for was never checked.
      if (!response || response.status() >= 400 || landed !== new URL(base + path).pathname) {
        broken.push(`${scheme} ${path}: ${response ? response.status() : "no response"}, ended on ${landed}`);
        continue;
      }
      // Let custom elements like the Lexxy editor finish rendering first.
      await page.waitForLoadState("networkidle", { timeout: 5000 }).catch(() => {});
      await page.addScriptTag({ content: axeSrc });
      const violations = await page.evaluate(async (tags) =>
        (await axe.run(document, { runOnly: tags })).violations.map((v) => ({
          rule: `${v.id} [${v.impact}] ${v.help}`,
          impact: v.impact,
          nodes: v.nodes.slice(0, 4).map((n) => `${n.target.join(" ")} :: ${(n.failureSummary || "").split("\n")[1] || ""}`),
          count: v.nodes.length,
        })), TAGS);
      checked += 1;
      for (const v of violations) {
        const entry = (failures[v.rule] ||= { impact: v.impact, where: [] });
        entry.where.push(`${scheme} ${path} (${v.count}): ${v.nodes.join(" | ")}`);
      }
    }
    await context.close();
  }
  await browser.close();

  let failing = 0;
  for (const [rule, { impact, where }] of Object.entries(failures)) {
    const fails = failOn.includes(impact);
    if (fails) failing += 1;
    console.log(`\n## ${fails ? "FAIL" : "note"} ${rule}`);
    where.forEach((line) => console.log(`  ${line}`));
  }
  broken.forEach((line) => console.log(`\n## FAIL page did not load: ${line}`));
  console.log(`\nChecked ${checked} page views (${pages.length} pages, light and dark); ` +
              `${failing} rule(s) failing on ${failOn.join(", ")}; ${Object.keys(failures).length - failing} noted.`);
  process.exitCode = failing || broken.length ? 1 : 0;
})();
