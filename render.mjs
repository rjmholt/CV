import { readFileSync, writeFileSync, existsSync, mkdtempSync, rmSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { pathToFileURL } from 'node:url';
import { execFileSync } from 'node:child_process';

const input = resolve(process.argv[2] ?? 'resume.json');
const output = resolve(process.argv[3] ?? 'cv');
const { basics, work, education } = JSON.parse(readFileSync(input, 'utf8'));
const esc = value => String(value).replaceAll('&', '&amp;').replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;').replaceAll('"', '&quot;');
const month = new Intl.DateTimeFormat('en-US', { year: 'numeric', month: 'short', timeZone: 'UTC' });
function date(value) {
    return value ? month.format(new Date(value.slice(0, 7) + '-01T00:00:00Z')) : 'Present';
}
function role(job) {
    const points = job.highlights ?? [];
    return `<article><div class="line"><h3>${esc(job.position)}</h3>
        <span>${date(job.startDate)} – ${date(job.endDate)}</span></div>
        <div class="team">${esc(job.summary)}</div>
        ${points.length ? `<ul>${points.map(p => `<li>${esc(p)}</li>`).join('')}</ul>` : ''}</article>`;
}
const groups = [];
for (const job of work) {
    const employer = job.company ?? job.name;
    if (groups.at(-1)?.employer !== employer) groups.push({ employer, jobs: [] });
    groups.at(-1).jobs.push(job);
}
const links = basics.profiles.filter(p => ['LinkedIn', 'GitHub'].includes(p.network) && p.url.startsWith('https://'))
    .map(p => `<a href="${esc(p.url)}">${esc(p.url.replace(/^https:\/\/(www\.)?/, '').replace(/\/$/, ''))}</a>`);
const html = `<!doctype html>
<html lang="en"><meta charset="utf-8"><title>${esc(basics.name)} | ${esc(basics.label)}</title>
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'">
<style>
@page { size: letter; margin: .55in .7in; }
body { max-width: 7.1in; margin: .55in auto; font: 10.5pt/1.32 Arial,sans-serif; color: #192834; }
@media print { body { margin: 0; } }
h1,h2,h3,p,ul { margin: 0; }
h1 { font: bold 30pt Georgia,serif; letter-spacing: -.8pt; }
header { border-bottom: 1.5pt solid #15665f; padding-bottom: 10pt; }
nav { margin: 4pt 0 8pt; font-size: 9.5pt; }
a { color: #125952; text-decoration: none; }
h2 { font-size: 13pt; color: #125952; margin: 12pt 0 4pt; break-after: avoid; }
article { margin-bottom: 6pt; break-inside: avoid; }
.line { display: flex; justify-content: space-between; align-items: baseline; gap: 6pt; }
h3 { font-size: 10.75pt; }
span,.team { color: #455364; font-size: 10pt; }
span { white-space: nowrap; }
ul { padding-left: 14pt; margin-top: 3pt; }
li { margin-top: 2pt; }
li::marker { color: #125952; }
</style>
<header><h1>${esc(basics.name)}</h1>
<nav>${[esc(basics.location.city), `<a href="mailto:${esc(basics.email)}">${esc(basics.email)}</a>`, ...links].join(' &nbsp;·&nbsp; ')}</nav>
<p>${esc(basics.summary)}</p></header>
<main>${groups.map(({ employer, jobs }) => `<section><h2>${esc(employer)}</h2>${jobs.map(role).join('')}</section>`).join('')}
<section><h2>Education</h2>${education.map(e => `<div class="line"><p><b>${esc(e.institution)}</b> · ${esc(e.studyType)}, ${esc(e.area)}</p><span>${esc(e.endDate.slice(0,4))}</span></div>`).join('')}</section></main></html>`;
writeFileSync(output + '.html', html);
const chrome = process.env.CHROME_BIN || [
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    '/usr/bin/google-chrome', '/usr/bin/chromium'
].find(file => existsSync(file));
if (!chrome) throw new Error('HTML saved. Set CHROME_BIN to a Chromium browser to print the PDF.');
const profile = mkdtempSync(join(tmpdir(), 'cv-chrome-'));
try {
    execFileSync(chrome, ['--headless', '--disable-background-networking', '--disable-sync', '--no-first-run',
        '--no-pdf-header-footer', `--user-data-dir=${profile}`, `--print-to-pdf=${output}.pdf`,
        pathToFileURL(output + '.html').href], { timeout: 30000 });
} finally {
    rmSync(profile, { recursive: true, force: true });
}
