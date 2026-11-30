import { Link } from 'react-router-dom';

/** A website-owned fallback, rendered after Hosting rewrites an unknown path. */
export function NotFoundPage() {
  return (
    <main className="mx-auto flex min-h-[60vh] max-w-3xl flex-col items-center justify-center px-6 text-center">
      <p className="text-sm font-semibold uppercase tracking-[0.2em] text-amber-700">404</p>
      <h1 className="mt-3 text-3xl font-bold text-stone-900">Page not found</h1>
      <p className="mt-4 text-stone-600">
        The public page you requested does not exist or may have moved.
      </p>
      <Link
        to="/"
        className="mt-8 rounded-md bg-stone-900 px-5 py-3 font-semibold text-white hover:bg-stone-700"
      >
        Return to the homepage
      </Link>
    </main>
  );
}
