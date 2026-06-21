"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const client_1 = require("@prisma/client");
const jsonwebtoken_1 = __importDefault(require("jsonwebtoken"));
const auth_1 = require("../middleware/auth");
const prisma_1 = require("../lib/prisma");
const router = (0, express_1.Router)();
// CREATE POST (Authenticated)
router.post("/", auth_1.authenticateToken, async (req, res, next) => {
    try {
        const { title, content, codeSnippet, postType, language, tags } = req.body;
        const userId = req.userId;
        if (!title || !title.trim() || !content || !content.trim()) {
            res.status(400).json({ error: "Title and content cannot be empty" });
            return;
        }
        if (!postType || !Object.values(client_1.PostType).includes(postType)) {
            res.status(400).json({ error: "Invalid or missing postType. Must be ERROR, SOLUTION, or OPEN_SOURCE" });
            return;
        }
        const tagList = Array.isArray(tags) ? tags.map((t) => t.trim().toLowerCase()).filter(Boolean) : [];
        const newPost = await prisma_1.prisma.post.create({
            data: {
                title: title.trim(),
                content: content.trim(),
                codeSnippet: codeSnippet || null,
                postType: postType,
                language: language || null,
                userId,
                tags: {
                    connectOrCreate: tagList.map((tagName) => ({
                        where: { name: tagName },
                        create: { name: tagName },
                    })),
                },
            },
            include: {
                user: {
                    select: {
                        id: true,
                        username: true,
                        fullName: true,
                        avatarUrl: true,
                    },
                },
                tags: true,
                reactions: true,
                _count: {
                    select: {
                        comments: true,
                        reactions: true,
                    },
                },
            },
        });
        res.status(201).json(newPost);
    }
    catch (error) {
        next(error);
    }
});
// GET ALL POSTS (FEED)
router.get("/", async (req, res, next) => {
    try {
        // Optionally identify the user if authorization header is present
        const authHeader = req.headers["authorization"];
        let requestingUserId = null;
        if (authHeader) {
            const token = authHeader.split(" ")[1];
            if (token) {
                try {
                    const decoded = jsonwebtoken_1.default.verify(token, process.env["JWT_SECRET"] || "super-secret-key-devloop");
                    requestingUserId = decoded.userId;
                }
                catch (_) { }
            }
        }
        const posts = await prisma_1.prisma.post.findMany({
            orderBy: {
                createdAt: "desc",
            },
            include: {
                user: {
                    select: {
                        id: true,
                        username: true,
                        fullName: true,
                        avatarUrl: true,
                    },
                },
                tags: true,
                reactions: {
                    select: {
                        userId: true,
                    },
                },
                _count: {
                    select: {
                        comments: true,
                        reactions: true,
                    },
                },
            },
        });
        // Add extra boolean flag for the client: userHasReacted
        const formattedPosts = posts.map((post) => {
            const hasReacted = requestingUserId ? post.reactions.some((r) => r.userId === requestingUserId) : false;
            return {
                ...post,
                userHasReacted: hasReacted,
            };
        });
        res.json(formattedPosts);
    }
    catch (error) {
        next(error);
    }
});
// GET POST BY ID
router.get("/:id", async (req, res, next) => {
    try {
        const id = req.params.id;
        const post = await prisma_1.prisma.post.findUnique({
            where: { id },
            include: {
                user: {
                    select: {
                        id: true,
                        username: true,
                        fullName: true,
                        avatarUrl: true,
                    },
                },
                tags: true,
                reactions: true,
                comments: {
                    orderBy: {
                        createdAt: "asc",
                    },
                    include: {
                        user: {
                            select: {
                                id: true,
                                username: true,
                                fullName: true,
                                avatarUrl: true,
                            },
                        },
                    },
                },
                _count: {
                    select: {
                        comments: true,
                        reactions: true,
                    },
                },
            },
        });
        if (!post) {
            res.status(404).json({ error: "Post not found" });
            return;
        }
        res.json(post);
    }
    catch (error) {
        next(error);
    }
});
// DELETE POST (Authenticated)
router.delete("/:id", auth_1.authenticateToken, async (req, res, next) => {
    try {
        const id = req.params.id;
        const userId = req.userId;
        const post = await prisma_1.prisma.post.findUnique({
            where: { id },
        });
        if (!post) {
            res.status(404).json({ error: "Post not found" });
            return;
        }
        if (post.userId !== userId) {
            res.status(403).json({ error: "You can only delete your own posts" });
            return;
        }
        await prisma_1.prisma.post.delete({
            where: { id },
        });
        res.json({ message: "Post deleted successfully" });
    }
    catch (error) {
        next(error);
    }
});
// TOGGLE REACTION (Authenticated)
router.post("/:id/react", auth_1.authenticateToken, async (req, res, next) => {
    try {
        const postId = req.params.id;
        const userId = req.userId;
        // Verify post exists
        const post = await prisma_1.prisma.post.findUnique({
            where: { id: postId },
        });
        if (!post) {
            res.status(404).json({ error: "Post not found" });
            return;
        }
        // Check if reaction already exists
        const existingReaction = await prisma_1.prisma.reaction.findUnique({
            where: {
                userId_postId: {
                    userId,
                    postId,
                },
            },
        });
        if (existingReaction) {
            // Toggle off: Delete reaction
            await prisma_1.prisma.reaction.delete({
                where: {
                    userId_postId: {
                        userId,
                        postId,
                    },
                },
            });
            res.json({ reacted: false, message: "Reaction removed" });
        }
        else {
            // Toggle on: Try to create reaction
            try {
                await prisma_1.prisma.reaction.create({
                    data: {
                        userId,
                        postId,
                    },
                });
                res.status(201).json({ reacted: true, message: "Reaction added" });
            }
            catch (dbError) {
                // P2002 is Prisma's code for unique constraint violation
                if (dbError.code === "P2002") {
                    res.status(400).json({ error: "Reaction already exists (Duplicate Request)" });
                    return;
                }
                throw dbError;
            }
        }
    }
    catch (error) {
        next(error);
    }
});
exports.default = router;
//# sourceMappingURL=posts.js.map