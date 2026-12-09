/**
 * ============================================================================
 * Decoupled Firebase Hosting Build Verifier
 * ============================================================================
 * Builds apps/website (hosting:public) and apps/web (hosting:admin) into their
 * own independent output directories with zero shared/combined dist/ assembly:
 *
 *   apps/website/dist -> hosting:public (santmat-satsang-prachar-public)
 *   apps/web/dist     -> hosting:admin  (santmat-satsang-prachar)
 */
import { execSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const legacyCombinedDist = path.join(root, 'dist');
const websiteDist = path.join(root, 'apps/website/dist');
const adminDist = path.join(root, 'apps/web/dist');

function run(cmd, cwd) {
  process.stdout.write(`\n▶ ${cmd}  (${path.relative(root, cwd) || '.'})\n`);
  execSync(cmd, { cwd, stdio: 'inherit' });
}

// Remove any legacy combined dist/ directory so it can never be deployed.
fs.rmSync(legacyCombinedDist, { recursive: true, force: true });

run('npm run build', path.join(root, 'apps/website'));
run('npm run build', path.join(root, 'apps/web'));

const fail = (msg) => {
  process.stderr.write(`\n✖ Build integrity check failed: ${msg}\n`);
  process.exit(1);
};

const websiteEntry = path.join(websiteDist, 'index.html');
const adminEntry = path.join(adminDist, 'index.html');
if (!fs.existsSync(websiteEntry)) fail('apps/website/dist/index.html missing');
if (!fs.existsSync(adminEntry)) fail('apps/web/dist/index.html missing');

const websiteHtml = fs.readFileSync(websiteEntry, 'utf8');
const adminHtml = fs.readFileSync(adminEntry, 'utf8');

if (!adminHtml.includes('/assets/')) {
  fail('admin index.html does not reference root /assets/* bundles');
}
if (adminHtml.includes('SANTMAT SATSANG PARCHAR | Digital Content')) {
  fail('admin index.html must not contain public website content');
}
if (websiteHtml.includes('एडमिन पोर्टल')) {
  fail('website index.html must not contain admin portal content');
}

process.stdout.write('\n✓ Decoupled website & admin builds verified.\n');
