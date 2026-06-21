"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const router = (0, express_1.Router)();
// GET DEV.TO ARTICLES
router.get("/devto", async (req, res, next) => {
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
        const formattedArticles = articles.map((article) => ({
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
    }
    catch (error) {
        next(error);
    }
});
exports.default = router;
//# sourceMappingURL=external.js.map