

const ATLAS_INDEX = [
  {
    title: "ATLAS 3.0 Global Platform",
    snippet: "Discover information, knowledge and global digital services.",
    url: "#home"
  },
  {
    title: "Global Legal Services",
    snippet: "Legal information, professional assistance and solutions.",
    url: "#solutions"
  },
  {
    title: "Global Real Estate",
    snippet: "Explore property opportunities and real estate projects.",
    url: "#solutions"
  },
  {
    title: "Pharmaceutical Exports",
    snippet: "Discover pharmaceutical products and export opportunities.",
    url: "#solutions"
  },
  {
    title: "Global Commerce",
    snippet: "Explore international trade and business opportunities.",
    url: "#solutions"
  }
];

const ATLAS_API = {
  async search(query) {
    const words = query.toLowerCase().trim().split(/\s+/);

    if (!query.trim()) return [];

    return ATLAS_INDEX.filter(item => {
      const content =
        (item.title + " " + item.snippet).toLowerCase();

      return words.some(word => content.includes(word));
    });
  }
};

window.ATLAS_API = ATLAS_API;
