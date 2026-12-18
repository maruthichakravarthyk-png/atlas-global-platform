

const ATLAS_API = {
  async search(query) {
    const q = query.trim();

    if (!q) return [];

    const url =
      "https://en.wikipedia.org/w/api.php" +
      "?action=query&list=search&srsearch=" +
      encodeURIComponent(q) +
      "&format=json&origin=*&srlimit=10";

    try {
      const response = await fetch(url);

      if (!response.ok) {
        throw new Error("Search service unavailable");
      }

      const data = await response.json();

      return (data.query?.search || []).map(item => ({
        title: item.title,
        snippet: item.snippet.replace(/<[^>]*>/g, ""),
        url:
          "https://en.wikipedia.org/wiki/" +
          encodeURIComponent(item.title.replace(/ /g, "_")),
        source: "Wikipedia"
      }));
    } catch (error) {
      console.error("ATLAS Search:", error);
      return [];
    }
  }
};

window.ATLAS_API = ATLAS_API;
