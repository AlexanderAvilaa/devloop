import { PostType } from "@prisma/client";
import { prisma } from "./lib/prisma";

async function runTests() {
  console.log("=== STARTING BACKEND DB CONSTRAINTS VERIFICATION ===");

  const testEmail = "testrunner@devloop.com";
  const testUsername = "testrunner";

  try {
    // 1. Cleanup existing test data if any
    console.log("1. Cleaning up existing test data...");
    await prisma.user.deleteMany({
      where: {
        OR: [
          { email: testEmail },
          { username: testUsername }
        ]
      }
    });

    // 2. Create a test User
    console.log("2. Creating a test User...");
    const user = await prisma.user.create({
      data: {
        email: testEmail,
        password: "hashedpassword123", // mocked hash
        username: testUsername,
        fullName: "Test Runner",
        bio: "Automated test script runner",
      },
    });
    console.log(`✔ User created with ID: ${user.id}`);

    // 3. Create a test Post
    console.log("3. Creating a test Post...");
    const post = await prisma.post.create({
      data: {
        title: "Test Post Title",
        content: "This is a test post content.",
        postType: PostType.ERROR,
        language: "typescript",
        userId: user.id,
        tags: {
          connectOrCreate: [
            { where: { name: "testing" }, create: { name: "testing" } },
            { where: { name: "typescript" }, create: { name: "typescript" } }
          ]
        }
      },
      include: {
        tags: true
      }
    });
    console.log(`✔ Post created with ID: ${post.id}`);
    console.log(`✔ Tags connected: ${post.tags.map(t => t.name).join(", ")}`);

    // 4. Create a test Comment
    console.log("4. Creating a test Comment...");
    const comment = await prisma.comment.create({
      data: {
        content: "This is a test comment",
        postId: post.id,
        userId: user.id
      }
    });
    console.log(`✔ Comment created with ID: ${comment.id}`);

    // 5. Create a Reaction
    console.log("5. Creating a Reaction...");
    const reaction = await prisma.reaction.create({
      data: {
        userId: user.id,
        postId: post.id
      }
    });
    console.log(`✔ Reaction created with ID: ${reaction.id}`);

    // 6. Test unique reaction constraint (should fail)
    console.log("6. Testing duplicate reaction constraint...");
    try {
      await prisma.reaction.create({
        data: {
          userId: user.id,
          postId: post.id
        }
      });
      console.error("❌ Error: Duplicate reaction was allowed!");
      process.exit(1);
    } catch (e: any) {
      if (e.code === "P2002") {
        console.log("✔ Duplicate reaction correctly blocked by unique constraint (P2002)!");
      } else {
        console.error("❌ Unexpected error during duplicate reaction test:", e);
        process.exit(1);
      }
    }

    // 7. Test Cascade Delete
    console.log("7. Testing Cascade Delete (Deleting User)...");
    await prisma.user.delete({
      where: { id: user.id }
    });
    console.log("✔ User deleted.");

    // Verify post is deleted
    const postCheck = await prisma.post.findUnique({ where: { id: post.id } });
    const commentCheck = await prisma.comment.findUnique({ where: { id: comment.id } });
    const reactionCheck = await prisma.reaction.findUnique({ where: { id: reaction.id } });

    if (!postCheck && !commentCheck && !reactionCheck) {
      console.log("✔ Cascade delete successful! Posts, comments, and reactions were deleted.");
    } else {
      console.error("❌ Error: Cascade delete did not clean up all records!");
      console.log({ postCheck, commentCheck, reactionCheck });
      process.exit(1);
    }

    console.log("\n=== ALL DB CONSTRAINTS VERIFIED SUCCESSFULLY ===");
  } catch (error) {
    console.error("❌ Database verification failed:", error);
    process.exit(1);
  } finally {
    await prisma.$disconnect();
  }
}

runTests();
