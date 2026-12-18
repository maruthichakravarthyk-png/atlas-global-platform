JavaScript

export async function onRequestGet({ request }) {
  const url = new URL(request.url);
  const query = url.searchParams.get("q")?.trim();

  if (!query) {
    return Response.json(
      { error: "Please enter a search query." },
      { status: 400 }
    );
  }

  if (query.length > 200) {
    return Response.json(
      { error: "Search query is too long." },
      { status: 400 }
    );
  }

  try {
    const api = new URL("https://en.wikipedia.org/w/api.php");

    api.searchParams.set("action", "query");
    api.searchParams.set("list", "search");
    api.searchParams.set("srsearch", query);
    api.searchParams.set("srlimit", "10");
    api.searchParams.set("format", "json");
    api.searchParams.set("origin", "*");

    const response = await fetch(api.toString());

    if (!response.ok) {
      throw new Error("Search provider unavailable");
    }

    const data = await response.json();

    const results = (data.query?.search || []).map(item => ({
      title: item.title,
      snippet: item.snippet.replace(/<[^>]*>/g, ""),
      url: `https://en.wikipedia.org/wiki/${encodeURIComponent(
        item.title.replace(/ /g, "_")
      )}`
    }));

    return Response.json({
      engine: "ATLAS 3.0",
      query,
      count: results.length,
      results
    });

  } catch (error) {
    return Response.json(
      { error: "ATLAS search is temporarily unavailable." },
      { status: 502 }
    );
  }
}
