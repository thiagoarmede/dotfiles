#!/usr/bin/env node
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { parseArgs } from "node:util";

const PELE_VERSION = "1.9.0";
const RENDER_LIMITS = { limit: 1_000_000, outputLimit: 8_000_000, maxEdges: 10_000 };
const USAGE = `Usage: render.mjs CHART.mmd [CHART2.mmd ...] [--html PAGE.html] [--title "Page title"]

Writes CHART.svg beside each CHART.mmd. With --html, also writes one page holding every chart.
Exit code: 0 when every chart renders, 1 when one fails, 2 on bad arguments.`;

const skillDir = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const theme = fs.readFileSync(path.join(skillDir, "references", "theme.css"), "utf8");

const parseCommand = () => {
  try {
    const { values, positionals } = parseArgs({
      allowPositionals: true,
      options: { html: { type: "string" }, title: { type: "string" }, help: { type: "boolean" } },
    });
    if (values.help || positionals.length === 0) return undefined;
    return { charts: positionals, html: values.html, title: values.title ?? "Statecharts" };
  } catch {
    return undefined;
  }
};

const loadPele = async () => {
  const cacheDir = path.join(process.env.XDG_CACHE_HOME ?? path.join(os.homedir(), ".cache"), "statechart");
  const entry = path.join(cacheDir, "node_modules", "pele", "dist", "pele.js");
  const installed = path.join(cacheDir, "node_modules", "pele", "package.json");
  const installedVersion = fs.existsSync(installed) ? JSON.parse(fs.readFileSync(installed, "utf8")).version : undefined;
  if (installedVersion !== PELE_VERSION) {
    fs.mkdirSync(cacheDir, { recursive: true });
    execFileSync("npm", ["install", "--prefix", cacheDir, "--no-save", "--silent", `pele@${PELE_VERSION}`], {
      stdio: "inherit",
    });
  }
  return import(pathToFileURL(entry).href);
};

const withTheme = (svg) => svg.replace(/^<svg[^>]*>/, (open) => `${open}<style>${theme}</style>`);

const chartTitle = (file, text) =>
  text.match(/^\s*%%\s*title:\s*(.+)$/m)?.[1].trim() ?? path.basename(file, path.extname(file));

const escapeHtml = (text) =>
  text.replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

const page = (title, sections) => `<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(title)}</title>
<style>
:root { color-scheme: light dark; --bg: #ffffff; --fg: #1c1c1c; --muted: #656565; }
@media (prefers-color-scheme: dark) { :root { --bg: #1f1f1f; --fg: #f5f5f5; --muted: #acacac; } }
body { margin: 0; padding: 24px 16px 64px; background: var(--bg); color: var(--fg); font: 16px/1.5 system-ui, sans-serif; }
main { max-width: 1200px; margin: 0 auto; }
h1 { font-size: 24px; margin: 0 0 24px; }
h2 { font-size: 18px; margin: 40px 0 12px; }
figure { margin: 0; overflow-x: auto; }
${theme}
</style>
</head>
<body>
<main>
<h1>${escapeHtml(title)}</h1>
${sections.map(({ title: heading, svg }) => `<section><h2>${escapeHtml(heading)}</h2><figure>${svg}</figure></section>`).join("\n")}
</main>
</body>
</html>
`;

const command = parseCommand();
if (command === undefined) {
  console.error(USAGE);
  process.exit(2);
}

const { render } = await loadPele();
const sections = [];
let failed = false;
for (const file of command.charts) {
  const text = fs.readFileSync(file, "utf8");
  try {
    const { svg } = render(text, RENDER_LIMITS);
    const out = path.join(path.dirname(file), `${path.basename(file, path.extname(file))}.svg`);
    fs.writeFileSync(out, withTheme(svg));
    sections.push({ title: chartTitle(file, text), svg });
    console.log(out);
  } catch (error) {
    failed = true;
    console.error(`${file}: ${error instanceof Error ? error.message : String(error)}`);
  }
}

if (command.html !== undefined && sections.length > 0) {
  fs.writeFileSync(command.html, page(command.title, sections));
  console.log(command.html);
}
process.exit(failed ? 1 : 0);
