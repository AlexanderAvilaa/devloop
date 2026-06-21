import { Router, Response } from "express";
import { authenticateToken, AuthenticatedRequest } from "../middleware/auth";
import { prisma } from "../lib/prisma";

const router = Router();

// CREATE COMMENT (Authenticated)
router.post("/", authenticateToken, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const { postId, content } = req.body;
    const userId = req.userId!;

    if (!postId) {
      res.status(400).json({ error: "postId is required" });
      return;
    }

    if (!content || !content.trim()) {
      res.status(400).json({ error: "Comment content cannot be empty" });
      return;
    }

    // Verify post exists
    const post = await prisma.post.findUnique({
      where: { id: postId },
    });

    if (!post) {
      res.status(404).json({ error: "Post not found" });
      return;
    }

    const comment = await prisma.comment.create({
      data: {
        content: content.trim(),
        postId,
        userId,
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
    });

    res.status(201).json(comment);
  } catch (error) {
    next(error);
  }
});

// DELETE COMMENT (Authenticated)
router.delete("/:id", authenticateToken, async (req: AuthenticatedRequest, res: Response, next) => {
  try {
    const id = req.params.id as string;
    const userId = req.userId!;

    const comment = await prisma.comment.findUnique({
      where: { id },
      include: {
        post: {
          select: {
            userId: true, // Post owner
          },
        },
      },
    });

    if (!comment) {
      res.status(404).json({ error: "Comment not found" });
      return;
    }

    // A comment can be deleted by its author OR by the owner of the post
    if (comment.userId !== userId && comment.post.userId !== userId) {
      res.status(403).json({ error: "You are not authorized to delete this comment" });
      return;
    }

    await prisma.comment.delete({
      where: { id },
    });

    res.json({ message: "Comment deleted successfully" });
  } catch (error) {
    next(error);
  }
});

export default router;
