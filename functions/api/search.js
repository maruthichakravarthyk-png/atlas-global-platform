const ALLOWED_ORIGINS = new Set(["https://atlas3o-global-site.pages.dev", "https://atlas-global-platform.pages.dev"]);

function response(data, status = 200, origin = "") {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
      "access-control-allow-origin": origin && ALLOWED_ORIGINS.has(origin) ? origin : "https://atlas3o-global-site.pages.dev",
      "vary": "Origin"
    }
  });
}

export async function onRequestOptions({ request }) {
  const origin = request.headers.get("Origin") || "";
  if (origin && !ALLOWED_ORIGINS.has(origin)) return new Response(null, { status: 403 });
  return new Response(null, {
    status: 204,
    headers: {
      "access-control-allow-origin": origin && ALLOWED_ORIGINS.has(origin) ? origin : "https://atlas3o-global-site.pages.dev",
      "access-control-allow-methods": "GET, OPTIONS",
      "access-control-allow-headers": "Content-Type",
      "access-control-max-age": "86400"
    }
  });
}

export async function onRequestGet({ request, env }) {
  const origin = request.headers.get("Origin") || "";
  if (origin && !ALLOWED_ORIGINS.has(origin)) return response({ error: "Origin not allowed." }, 403, origin);

  const url = new URL(request.url);
  const query = (url.searchParams.get("q") || "").trim();
  if (query.length < 2) return response({ error: "Enter at least two characters." }, 400, origin);
  if (query.length > 200) return response({ error: "Search query is too long." }, 400, origin);

  const apiKey = env.FIRECRAWL_API_KEY;
  if (!apiKey) return response({ error: "Global search setup is incomplete: add FIRECRAWL_API_KEY as a Cloudflare Pages secret.", setupRequired: true }, 503, origin);

  try {
    const upstream = await fetch("https://api.firecrawl.dev/v2/search", {
      method: "POST",
      headers: { "Authorization": "Bearer " + apiKey, "Content-Type": "application/json" },
      body: JSON.stringify({ query, limit: 10, sources: [{ type: "web" }] })
    });
    if (!upstream.ok) return response({ error: "Global search provider is temporarily unavailable." }, 502, origin);

    const data = await upstream.json();
    const rows = Array.isArray(data.data?.web) ? data.data.web : [];
    const terms = query.toLocaleLowerCase().split(/\s+/).filter(Boolean);
    const seen = new Set();

    function cleanText(value) {
      return String(value || "")
        // Convert Markdown links to readable link text; strip leftover Markdown
        // when an upstream snippet has been truncated mid-link.
        .replace(/\[([^\]]+)\]\([^)]*\)/g, "$1")
        .replace(/\[([^\]]+)\]\(/g, "$1")
        .replace(/\]\([^)]*\)/g, "")
        .replace(/\]\(/g, "")
        .replace(/\*\*|__|~~|\`/g, "")
        .replace(/^\s{0,3}#{1,6}\s*/gm, "")
        // Firecrawl can occasionally concatenate the search term and
        // metadata label ("Indiacategory - Indiacategory"). Remove both forms.
        .replace(/\bIndia\s*category\b/gi, " ")
        .replace(/\bcategory\s*[-:|]?\s*/gi, " ")
        .replace(/\bIndia\s*[-–—]\s*\b/gi, " ")
        .replace(/\b(?:India\s*-\s*)?\d+\s+hours?\s+ago\b/gi, " ")
        .replace(/\b(?:January|February|March|April|May|June|July|August|September|October|November|December)\s+\d{1,2},\s+\d{4}\b/gi, " ")
        .replace(/https?:\/\/\S+/gi, " ")
        .replace(/[\[\]_*~|]+/g, " ")
        .replace(/\s+/g, " ")
        .replace(/^[\s,:;–-]+|[\s,:;–-]+$/g, "")
        .trim();
    }

    const results = rows.map(item => {
      const title = cleanText(item.title || "Untitled result").slice(0, 180);
      let snippetText = cleanText(item.description || "");
      // Avoid repeating the page title at the beginning of its description.
      if (title && snippetText.toLocaleLowerCase().startsWith(title.toLocaleLowerCase())) {
        snippetText = snippetText.slice(title.length).replace(/^[:\s–—-]+/, "");
      }
      const snippet = snippetText.slice(0, 420);
      const resultUrl = String(item.url || "");
      const haystack = (title + " " + snippet).toLocaleLowerCase();
      const titleText = title.toLocaleLowerCase();
      const score = terms.reduce((total, term) =>
        total + (titleText.includes(term) ? 5 : haystack.includes(term) ? 1 : 0), 0);
      return { title, snippet, url: resultUrl, score };
    }).filter(item => {
      if (!/^https?:\/\//i.test(item.url) || item.score < 1) return false;
      let canonical;
      try {
        const parsed = new URL(item.url);
        canonical = parsed.hostname.replace(/^www\./, "") + parsed.pathname.replace(/\/$/, "");
      } catch { return false; }
      if (seen.has(canonical)) return false;
      seen.add(canonical);
      return true;
    }).sort((a, b) => b.score - a.score).slice(0, 8)
      .map(({ title, snippet, url }) => ({ title, snippet, url }));

    return response({ engine: "ATLAS 3.O Global Search", query, count: results.length, results }, 200, origin);
  } catch {
    return response({ error: "ATLAS global search is temporarily unavailable. Please try again." }, 502, origin);
  }
}
