

export async function onRequestGet({ request, env }) {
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

  const apiKey = env.FIRECRAWL_API_KEY;

  if (!apiKey) {
    return Response.json(
      { error: "Search service is not configured." },
      { status: 500 }
    );
  }

  try {
    const response = await fetch(
      "https://api.firecrawl.dev/v2/search",
      {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${apiKey}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          query,
          limit: 10,
          sources: [{ type: "web" }]
        })
      }
    );

    if (!response.ok) {
      return Response.json(
        { error: "Search provider returned an error." },
        { status: 502 }
      );
    }

    const data = await response.json();
    const webResults = data.data?.web || [];

    const results = webResults.map(item => ({
      title: item.title || "Untitled result",
      snippet: item.description || "",
      url: item.url || ""
    })).filter(item => item.url);

    return Response.json({
      engine: "ATLAS 3.0",
      provider: "Firecrawl",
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
