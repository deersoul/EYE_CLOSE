import policy from "../docs/privacy-policy.txt";

const gamePath = "/EYE_CLOSE";
const shareURL = "https://deersoul6662.xyz" + gamePath;
const privacyPath = gamePath + "/privacy-policy";

// Use the same document as the offline Flutter view. No game runtime required.
const content = policy.trim().split(/\r?\n\r?\n/).map((block, index) => {
  const tag = index === 0 ? "h1" : /^\d+\. /.test(block) ? "h2" : "p";
  const text = block.replaceAll("&", "&amp;").replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;").replaceAll('"', "&quot;")
    .replace(/https:\/\/[^\s)]+/g, '<a href="$&">$&</a>')
    .replaceAll("deersoul6662@naver.com", '<a href="mailto:deersoul6662@naver.com">deersoul6662@naver.com</a>');
  return `<${tag}>${text}</${tag}>`;
}).join("\n");

const privacyHTML = `<!doctype html>
<html lang="ko">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>눈감아 개인정보처리방침</title>
  <link rel="canonical" href="${shareURL}/privacy-policy">
  <style>
    body { margin: auto; max-width: 42rem; padding: 3rem 1.35rem; background: #101316;
           color: #e2e3e3; font: 1rem/1.8 system-ui, sans-serif; overflow-wrap: anywhere; word-break: keep-all }
    h1, h2 { line-height: 1.45; color: #fff5e4 }
    h1 { margin: 0 0 1.5rem; font-size: clamp(1.4rem,5vw,2rem) }
    h2 { margin-top: 2.2rem; font-size: 1.22rem; color: #ffd592 }
    p { white-space: pre-line }
    a { color: #bbdafa; text-underline-offset: .2em }
  </style>
</head>
<body><main>${content}</main></body>
</html>`;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === privacyPath || url.pathname === privacyPath + "/") {
      if (request.method !== "GET" && request.method !== "HEAD") {
        return new Response(null, {status: 405, headers: {Allow: "GET, HEAD"}});
      }
      return new Response(request.method === "HEAD" ? null : privacyHTML, {
        headers: {"Content-Type": "text/html; charset=utf-8", "Cache-Control": "no-cache, no-transform"},
      });
    }
    if (url.pathname.startsWith(gamePath + "/")) {
      return env.ASSETS.fetch(request);
    }
    // Cloudflare matches the query string too. Ignore unrelated paths that
    // happen to start with the same letters as the game.
    if (url.pathname !== gamePath) return fetch(request);
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response(null, {status: 405, headers: {Allow: "GET, HEAD"}});
    }

    // Fetch a fresh HTML representation without the caller's old validators.
    // Keep Flutter's base href and all image URLs anchored under /EYE_CLOSE/.
    const page = await env.ASSETS.fetch(new URL(gamePath + "/", url));
    if (!page.ok) return page;
    const headers = new Headers(page.headers);
    for (const name of ["ETag", "Last-Modified", "Content-Length"]) {
      headers.delete(name);
    }
    headers.set("Cache-Control", "no-cache");
    if (request.method === "HEAD") return new Response(null, {headers});
    return new HTMLRewriter()
      .on('link[rel="canonical"]', {
        element(el) { el.setAttribute("href", shareURL); },
      })
      .on('meta[property="og:url"]', {
        element(el) { el.setAttribute("content", shareURL); },
      })
      .transform(new Response(page.body, {headers}));
  },
};
