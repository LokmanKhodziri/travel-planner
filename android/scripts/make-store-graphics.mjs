import { createRequire } from "node:module";
import { readFile, mkdir } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const require = createRequire(
  new URL("../../travel-planner-web/package.json", import.meta.url),
);
const { chromium } = require("playwright");

const here = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.resolve(here, "../play-store");
const shotsDir = path.join(outDir, "screenshots");
await mkdir(shotsDir, { recursive: true });

const logo = await readFile(
  path.resolve(here, "../../travel-planner-web/public/logo.png"),
);
const logoData = `data:image/png;base64,${logo.toString("base64")}`;

const browser = await chromium.launch({
  executablePath: "/usr/bin/google-chrome",
  headless: true,
  args: ["--no-sandbox"],
});

// 1024x500 feature graphic
const graphic = await browser.newContext({
  viewport: { width: 1024, height: 500 },
  deviceScaleFactor: 1,
});
const gp = await graphic.newPage();
await gp.setContent(`<!doctype html>
<html><head>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Fraunces:ital,wght@0,600;1,600&family=Manrope:wght@500;700&display=swap" rel="stylesheet">
<style>
  * { box-sizing: border-box; }
  body { margin:0; width:1024px; height:500px; overflow:hidden; background:#0a3d30; color:#f7f1e6; font-family:'Manrope',sans-serif; }
  .lattice { position:absolute; inset:0; background-image: repeating-linear-gradient(45deg, rgba(255,252,246,.055) 0 1px, transparent 1px 22px), repeating-linear-gradient(-45deg, rgba(255,252,246,.055) 0 1px, transparent 1px 22px); }
  .glow { position:absolute; width:420px; height:420px; border-radius:999px; background:radial-gradient(circle, rgba(201,138,46,.28), transparent 68%); right:-80px; top:-140px; }
  .brand { position:absolute; left:64px; top:52px; display:flex; align-items:center; gap:14px; }
  .brand img { width:60px; height:60px; border-radius:999px; background:#f7f1e6; padding:5px; }
  .brand .name { font-family:'Fraunces',serif; font-size:31px; font-weight:600; letter-spacing:-.02em; }
  .eyebrow { position:absolute; left:64px; top:146px; font-size:12px; font-weight:700; letter-spacing:.22em; text-transform:uppercase; color:#f2cd85; }
  h1 { position:absolute; left:64px; top:172px; margin:0; width:600px; font-family:'Fraunces',serif; font-size:55px; line-height:1.02; letter-spacing:-.03em; font-weight:600; }
  h1 em { color:#63d6ae; font-style:italic; }
  .sub { position:absolute; left:64px; top:370px; width:540px; font-size:17px; line-height:1.55; color:#d9e5dd; }
  .arch { position:absolute; right:56px; top:32px; width:292px; height:436px; border-radius:999px 999px 26px 26px; overflow:hidden; border:1px solid rgba(255,255,255,.18); box-shadow:0 30px 60px rgba(0,0,0,.35); }
  .arch img { width:100%; height:100%; object-fit:cover; }
  .arch:after { content:''; position:absolute; inset:0; background:linear-gradient(to top, rgba(10,61,48,.55), transparent 55%); }
  .pill { position:absolute; right:86px; top:48px; border-radius:999px; background:rgba(255,252,246,.92); color:#17241f; padding:9px 14px; font-size:12px; font-weight:700; box-shadow:0 8px 20px rgba(0,0,0,.2); }
  .pill span { display:inline-block; width:7px; height:7px; border-radius:999px; background:#0f5b47; margin-right:7px; }
</style></head>
<body>
  <div class="lattice"></div><div class="glow"></div>
  <div class="brand"><img src="${logoData}" alt=""><div class="name">Musafir<span style="color:#c98a2e">·</span>Go</div></div>
  <div class="eyebrow">Prayer-aware travel planning</div>
  <h1>Plan the journey.<br><em>Keep the prayer.</em></h1>
  <div class="sub">Itineraries, prayer times, Halal food, budgets and offline maps — one calm planner for the way you actually travel.</div>
  <div class="arch"><img src="https://images.unsplash.com/photo-1591604129939-f1efa4d9f7fa?auto=format&fit=crop&w=700&q=80" alt=""></div>
  <div class="pill"><span></span>Next prayer · Fajr 06:01</div>
</body></html>`, { waitUntil: "networkidle" });
await gp.evaluate(() => document.fonts.ready);
await gp.waitForTimeout(1000);
await gp.screenshot({ path: path.join(outDir, "feature-graphic.png") });
await graphic.close();

// 1080x1920 phone screenshots from the live app
const web = "https://musafirgo.vercel.app";
const api = `${web}/backend`;
const ctx = await browser.newContext({
  viewport: { width: 540, height: 960 },
  deviceScaleFactor: 2,
  isMobile: true,
  hasTouch: true,
  colorScheme: "light",
});
const page = await ctx.newPage();
const email = `playstore+${Date.now()}@example.com`;
const password = "PlayStoreDemo123!";

await page.goto(`${web}/login`, { waitUntil: "networkidle", timeout: 90000 });
await page.getByRole("button", { name: /Create an email account/i }).click();
await page.locator('input[name="name"]').fill("Aisyah");
await page.locator('input[name="email"]').fill(email);
await page.locator('input[name="password"]').fill(password);
await page.getByRole("button", { name: /Sign Up with Email/i }).click();
await page.waitForURL("**/dashboard", { timeout: 60000 });
await page.waitForTimeout(1500);
await page.addStyleTag({
  content:
    "nav.sticky { background-color: #f7f1e6 !important; backdrop-filter: none !important; }",
});

const dismiss = page.getByLabel("Dismiss email verification reminder");
if (await dismiss.count()) await dismiss.click();
await page.waitForTimeout(400);

async function scrollToText(text) {
  const node = page.getByText(text, { exact: false }).first();
  await node.evaluate((el) => {
    const top = el.getBoundingClientRect().top + window.scrollY;
    window.scrollTo({ top: Math.max(0, top - 88), behavior: "instant" });
  });
  await page.waitForTimeout(600);
}

await page.evaluate(() => window.scrollTo(0, 0));
await page.waitForTimeout(500);
await page.screenshot({ path: path.join(shotsDir, "01-dashboard.png") });

await scrollToText("Recent trips");
await page.screenshot({ path: path.join(shotsDir, "06-start-here.png") });

await page.getByRole("button", { name: /Explore a sample trip/i }).click();
await page.waitForURL(/\/trips\/(?!new)[^/]+$/, { timeout: 60000 });
await page.waitForTimeout(3000);
await page.evaluate(() => window.scrollTo(0, 0));
await page.waitForTimeout(500);
await page.screenshot({ path: path.join(shotsDir, "02-trip-overview.png") });

await page.getByRole("tab", { name: /^Planner/ }).click();
await page.waitForTimeout(2500);
await scrollToText("Day-by-day planner");
await page.screenshot({ path: path.join(shotsDir, "03-planner.png") });

await page.getByRole("tab", { name: /^Map/ }).click();
await page.waitForTimeout(3200);
await scrollToText("THE ROUTE");
await page.waitForTimeout(800);
await page.screenshot({ path: path.join(shotsDir, "04-offline-map.png") });

await page.getByRole("tab", { name: /^Expenses/ }).click();
await page.waitForTimeout(2200);
await scrollToText("Travel expenses");
await page.screenshot({ path: path.join(shotsDir, "05-expenses.png") });

await page.request.delete(`${api}/api/auth/me`, {
  data: { password, confirm: "DELETE" },
});
await ctx.close();
await browser.close();
console.log("Play Store graphics written to", outDir);
