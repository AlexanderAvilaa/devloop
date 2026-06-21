import { Router, Response } from "express";
import { PostType } from "@prisma/client";
import jwt from "jsonwebtoken";
import { authenticateToken, AuthenticatedRequest } from "../middleware/auth";
import { prisma } from "../lib/prisma";

const router = Router();

// CREATE POST (Authenticated)
router.post("/", authenticateToken, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { title, content, codeSnippet, postType, language, tags } = req.body;
    const userId = req.userId!;

    if (!title || !title.trim() || !content || !content.trim()) {
      res.status(400).json({ error: "Title and content cannot be empty" });
      return;
    }

    if (!postType || !Object.values(PostType).includes(postType)) {
      res.status(400).json({ error: "Invalid or missing postType. Must be ERROR, SOLUTION, or OPEN_SOURCE" });
      return;
    }

    const tagList = Array.isArray(tags) ? tags.map((t: string) => t.trim().toLowerCase()).filter(Boolean) : [];

    const newPost = await prisma.post.create({
      data: {
        title: title.trim(),
        content: content.trim(),
        codeSnippet: codeSnippet || null,
        postType: postType as PostType,
        language: language || null,
        userId,
        tags: {
          connectOrCreate: tagList.map((tagName: string) => ({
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
  } catch (error) {
    next(error);
  }
});

// GET ALL POSTS (FEED)
router.get("/", async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    // Optionally identify the user if authorization header is present
    const authHeader = req.headers["authorization"];
    let requestingUserId: string | null = null;
    if (authHeader) {
      const token = authHeader.split(" ")[1];
      if (token) {
        try {
          const decoded = jwt.verify(token, process.env["JWT_SECRET"] || "super-secret-key-devloop") as any;
          requestingUserId = decoded.userId;
        } catch (_) {}
      }
    }

    const posts = await prisma.post.findMany({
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
  } catch (error) {
    next(error);
  }
});

// GET POST BY ID
router.get("/:id", async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const id = req.params.id as string;

    const post = await prisma.post.findUnique({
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
  } catch (error) {
    next(error);
  }
});

// DELETE POST (Authenticated)
router.delete("/:id", authenticateToken, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const id = req.params.id as string;
    const userId = req.userId!;

    const post = await prisma.post.findUnique({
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

    await prisma.post.delete({
      where: { id },
    });

    res.json({ message: "Post deleted successfully" });
  } catch (error) {
    next(error);
  }
});

// TOGGLE REACTION (Authenticated)
router.post("/:id/react", authenticateToken, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const postId = req.params.id as string;
    const userId = req.userId!;

    // Verify post exists
    const post = await prisma.post.findUnique({
      where: { id: postId },
    });

    if (!post) {
      res.status(404).json({ error: "Post not found" });
      return;
    }

    // Check if reaction already exists
    const existingReaction = await prisma.reaction.findUnique({
      where: {
        userId_postId: {
          userId,
          postId,
        },
      },
    });

    if (existingReaction) {
      // Toggle off: Delete reaction
      await prisma.reaction.delete({
        where: {
          userId_postId: {
            userId,
            postId,
          },
        },
      });
      res.json({ reacted: false, message: "Reaction removed" });
    } else {
      // Toggle on: Try to create reaction
      try {
        await prisma.reaction.create({
          data: {
            userId,
            postId,
          },
        });
        res.status(201).json({ reacted: true, message: "Reaction added" });
      } catch (dbError: any) {
        // P2002 is Prisma's code for unique constraint violation
        if (dbError.code === "P2002") {
          res.status(400).json({ error: "Reaction already exists (Duplicate Request)" });
          return;
        }
        throw dbError;
      }
    }
  } catch (error) {
    next(error);
  }
});

export default router;
