"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const bcrypt_1 = __importDefault(require("bcrypt"));
const jsonwebtoken_1 = __importDefault(require("jsonwebtoken"));
const prisma_1 = require("../lib/prisma");
const router = (0, express_1.Router)();
const JWT_SECRET = process.env["JWT_SECRET"] || "super-secret-key-devloop";
// REGISTER
router.post("/register", async (req, res, next) => {
    try {
        const { email, password, username, fullName, bio, avatarUrl } = req.body;
        if (!email || !password || !username || !fullName) {
            res.status(400).json({ error: "Missing required fields (email, password, username, fullName)" });
            return;
        }
        // Hash the password
        const hashedPassword = await bcrypt_1.default.hash(password, 10);
        try {
            const newUser = await prisma_1.prisma.user.create({
                data: {
                    email,
                    password: hashedPassword,
                    username,
                    fullName,
                    bio: bio || null,
                    avatarUrl: avatarUrl || null,
                },
            });
            // Generate token
            const token = jsonwebtoken_1.default.sign({ userId: newUser.id }, JWT_SECRET, { expiresIn: "30d" });
            res.status(201).json({
                token,
                user: {
                    id: newUser.id,
                    email: newUser.email,
                    username: newUser.username,
                    fullName: newUser.fullName,
                    bio: newUser.bio,
                    avatarUrl: newUser.avatarUrl,
                    createdAt: newUser.createdAt,
                },
            });
        }
        catch (dbError) {
            if (dbError.code === "P2002") {
                // Unique constraint violation in Prisma
                const target = dbError.meta?.target || [];
                res.status(400).json({ error: `User with this ${target.join(" or ")} already exists` });
                return;
            }
            throw dbError;
        }
    }
    catch (error) {
        next(error);
    }
});
// LOGIN
router.post("/login", async (req, res, next) => {
    try {
        const { email, username, password } = req.body;
        if ((!email && !username) || !password) {
            res.status(400).json({ error: "Email/username and password are required" });
            return;
        }
        // Find user by email or username
        const user = await prisma_1.prisma.user.findFirst({
            where: {
                OR: [
                    email ? { email } : {},
                    username ? { username } : {},
                ],
            },
        });
        if (!user) {
            res.status(401).json({ error: "Invalid email/username or password" });
            return;
        }
        // Verify password
        const isPasswordValid = await bcrypt_1.default.compare(password, user.password);
        if (!isPasswordValid) {
            res.status(401).json({ error: "Invalid email/username or password" });
            return;
        }
        // Generate token
        const token = jsonwebtoken_1.default.sign({ userId: user.id }, JWT_SECRET, { expiresIn: "30d" });
        res.json({
            token,
            user: {
                id: user.id,
                email: user.email,
                username: user.username,
                fullName: user.fullName,
                bio: user.bio,
                avatarUrl: user.avatarUrl,
                createdAt: user.createdAt,
            },
        });
    }
    catch (error) {
        next(error);
    }
});
exports.default = router;
//# sourceMappingURL=auth.js.map