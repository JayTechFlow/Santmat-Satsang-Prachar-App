# Firebase Hosting: public-site isolation

## Production site mapping

| Target | Hosting site ID | Content | Domains |
| --- | --- | --- | --- |
| `admin` | `santmat-satsang-prachar` | Existing Admin deployment, unchanged | `santmat-satsang-prachar.web.app`, `santmat-satsang-prachar.firebaseapp.com` |
| `public` | `santmat-satsang-prachar-public` | `apps/website/dist` | `santmat-satsang-prachar-public.web.app`; custom domain migration pending |

The Admin target keeps its existing build command, output directory, rewrites, headers, and cache policy. A public release must use only `hosting:public`; it must never deploy the Admin target.

The public website has an independent Vite build output and its own SPA rewrite, headers, asset caching, legacy legal-page redirects, and website-owned not-found screen. It contains no hostname redirect to the Admin site.

## Public release

```powershell
# Validate the public app
npm --prefix apps/website run lint
npm --prefix apps/website run test
npm --prefix apps/website run build

# Deploy public content only
firebase deploy --only hosting:public --project santmat-satsang-prachar
```

Do not run `firebase deploy --only hosting:admin` as part of a public release.

## Custom-domain migration: Firebase Console

Firebase Hosting permits a custom domain to be connected to only one Hosting site. The custom domain is currently attached to the Admin/default site, so move it only after the public default URL has been verified.

1. Open [Firebase Hosting Sites](https://console.firebase.google.com/project/santmat-satsang-prachar/hosting/sites).
2. Select `santmat-satsang-prachar` and record the status of `santmatsatsangparchar.in`. Do **not** modify either Firebase default domain.
3. Remove **only** `santmatsatsangparchar.in` from that site.
4. Select `santmat-satsang-prachar-public` and choose **Add custom domain**.
5. Enter `santmatsatsangparchar.in`. Follow the wizard's verification steps exactly. Preserve all unrelated DNS records (especially MX, SPF, DKIM, and unrelated TXT records).
6. If offered, use the migration/advanced setup path so Firebase can verify ownership and provision SSL before traffic is switched. The existing A record is `199.36.158.100`; change DNS only if the Firebase wizard explicitly requires it.
7. Wait until the public site's domain status is **Connected**, then verify `/`, `/privacy-policy`, `/terms`, and an unknown route over HTTPS.

Firebase's custom-domain documentation confirms that a custom domain can attach to one Hosting site at a time and documents the Console setup/SSL workflow. The multi-site documentation confirms that sites in one project can share Firebase backend resources while serving separate content.
