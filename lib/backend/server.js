import express from "express";
import cors from "cors";
import { answer } from "./query.js";
import { indexPdf } from "./index.js";

const app = express();

app.use(cors());
app.use(express.json());

// Query endpoint
app.post("/api/finchat", async (req, res) => {
  const { question } = req.body;
  if (!question || question.trim() === "") {
    return res.status(400).json({ error: "Question is required" });
  }

  const conversationId = req.headers["x-conversation-id"] || "default";

  const reply = await answer(question, conversationId);

  res.json({
    success: true,
    answer: reply,
  });
});

// NEW: Indexing endpoint
app.post("/api/index", async (req, res) => {
  const { pdfUrl } = req.body;
  
  if (!pdfUrl) {
    return res.status(400).json({ error: "PDF URL is required" });
  }

  try {
    const result = await indexPdf(pdfUrl);
    
    if (result.success) {
      res.json({ 
        success: true, 
        message: result.message 
      });
    } else {
      res.status(500).json({ 
        success: false, 
        error: result.error 
      });
    }
  } catch (error) {
    res.status(500).json({ 
      success: false, 
      error: error.message 
    });
  }
});

app.listen(3000, () => {
  console.log("🚀 FinChat RAG API server running on port 3000");
  console.log("📁 Indexing endpoint: POST /api/index");
  console.log("💬 Query endpoint: POST /api/finchat");
});