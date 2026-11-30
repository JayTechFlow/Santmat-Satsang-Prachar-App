import { describe, expect, it } from 'vitest';
import fs from 'node:fs';
import path from 'node:path';
import { getCanonicalUrl, PUBLIC_SITE_URL } from '../config/siteConfig';

describe('public website domain and routing isolation', () => {
  const appRoot = path.resolve(__dirname, '../..');

  it('keeps all public canonicals on the custom domain', () => {
    expect(PUBLIC_SITE_URL).toBe('https://santmatsatsangparchar.in');
    expect(getCanonicalUrl('/privacy-policy')).toBe('https://santmatsatsangparchar.in/privacy-policy');
    expect(getCanonicalUrl('/terms')).toBe('https://santmatsatsangparchar.in/terms');
  });

  it('has no default-domain or admin redirect in its HTML shell', () => {
    const html = fs.readFileSync(path.join(appRoot, 'index.html'), 'utf8');
    expect(html).not.toContain('santmat-satsang-prachar.web.app');
    expect(html).not.toContain('santmat-satsang-prachar.firebaseapp.com');
    expect(html).not.toContain('window.location.replace');
  });

  it('keeps the real privacy route and a website-owned not-found page', () => {
    const app = fs.readFileSync(path.join(appRoot, 'src/app/App.tsx'), 'utf8');
    expect(app).toContain('path="/privacy-policy"');
    expect(app).toContain('<NotFoundPage />');
    expect(fs.existsSync(path.join(appRoot, 'public/privacy-policy.html'))).toBe(true);
  });
});
