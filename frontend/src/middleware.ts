// SharePwd.io — Burn After Reading
// Zero-knowledge secret sharing. Client-side AES-256-GCM encryption, secrets self-destruct after viewing.
// Copyright (c) 2025-2026 Antonin HILY — CTO, Jizo AI

import createMiddleware from "next-intl/middleware";
import { routing } from "./i18n/navigation";

/**
 * Locale routing only. Do NOT post-process the Location header here.
 *
 * Read this before "fixing" redirects in this file: it has been tried, it
 * broke production twice, and both failures are reproducible.
 *
 * The locale middleware answers a path with no locale prefix (/s/<token>)
 * with a redirect to the prefixed one (/en/s/<token>), and builds that
 * Location as an absolute URL derived from the request URL. Inside a
 * container that URL carries the container's own hostname and the port the
 * app listens on — http://a1b2c3d4:3000/en/s/<token> — never the public
 * origin. Next.js then strips that origin on its way out, so what reaches
 * the client is a relative reference it resolves against the URL it actually
 * requested. The public scheme, host and port are therefore correct by
 * construction, and no deployment-specific knowledge belongs in this file.
 *
 * Two things must not be done to that Location:
 *
 *  - Rewriting its host to the public one, from X-Forwarded-Host. That was
 *    done between May and December 2026. It made the Location differ from
 *    the origin Next.js compares against, so Next.js stopped stripping it,
 *    and the internal port went out to clients as
 *    https://sharepwd.io:3000/en/s/<token> — unreachable, so every recipient
 *    of a share link got a timeout. The URL host setter keeps the existing
 *    port when the value it is given carries none, which is why patching the
 *    host alone left the port in place.
 *
 *  - Replacing it with a relative reference ourselves. Next.js parses the
 *    Location of a middleware response with new URL() and no base, so a
 *    relative value raises ERR_INVALID_URL and every page of the site answers
 *    500.
 *
 * Deployments behind a proxy need nothing here. Reverse proxy settings belong
 * in the proxy: deploy/nginx/nginx.conf forwards the usual X-Forwarded-*
 * headers and carries a last-resort proxy_redirect that strips the app port
 * from any Location that still shows it.
 *
 * Regression guard: ops/check-redirects.sh, run by the daily health check,
 * asserts that share links redirect without a port and reach a 200.
 */
export default createMiddleware(routing);

export const config = {
  matcher: ["/((?!_next|v1|analytics|.*\\..*).*)"],
};
