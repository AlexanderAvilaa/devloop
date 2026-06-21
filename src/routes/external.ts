import { Router, Response, Request } from "express";

const router = Router();

// GET DEV.TO ARTICLES
router.get("/devto", async (req: Request, res: Response, next) => {
  try {
    const response = await fetch("https://dev.to/api/articles?tag=beginners&per_page=5", {
      headers: {
        "User-Agent": "DevLoop-Backend",
      },
    });

    if (!response.ok) {
      res.status(response.status).json({ error: "Failed to fetch articles from Dev.to" });
      return;
    }

    const articles = await response.json();

    // Map to a clean, standardized format for our client
    const formattedArticles = (articles as any[]).map((article: any) => ({
      id: `devto-${article.id}`,
      title: article.title,
      description: article.description,
      url: article.url,
      coverImage: article.cover_image,
      publishedAt: article.published_at,
      user: {
        name: article.user?.name,
        profileImage: article.user?.profile_image,
      },
      tags: article.tag_list || [],
      postType: "EXTERNAL_DEVTO",
    }));

    res.json(formattedArticles);
  } catch (error) {
    next(error);
  }
});

export default router;
