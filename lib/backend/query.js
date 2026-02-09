import { HuggingFaceTransformersEmbeddings } from "@langchain/community/embeddings/huggingface_transformers";
import { QdrantVectorStore } from "@langchain/qdrant";
import * as dotenv from "dotenv";
dotenv.config();
import Groq from "groq-sdk";

const groq = new Groq({ apiKey: process.env.GROQ_API_KEY });
import { getHistory, saveHistory } from "./store.js";

export const answer = async (question, conversationId = "default") => {
  const embeddings = new HuggingFaceTransformersEmbeddings({
    model: "Xenova/all-MiniLM-L6-v2",
  });

  const vectorStore = await QdrantVectorStore.fromExistingCollection(
    embeddings,
    {
      url: process.env.QDRANT_ENDPOINT,
      apiKey: process.env.QDRANT_API_KEY,
      collectionName: "finchat", // Changed from "environment" to "finchat"
    },
  );

  const searchResults = await vectorStore.similaritySearch(question, 10);

  const context = searchResults
    .map((result, i) => `Source ${i + 1}:\n${result.pageContent}`)
    .join("\n\n--\n\n");

  const history = await getHistory(conversationId);

  let historyContext = "";
  if (history.length > 0) {
    historyContext = "\n\nPrevious conversation (most recent first):\n";
    [...history].reverse().forEach((item, i) => {
      historyContext += `Q: ${item.question}\nA: ${item.answer}\n\n`;
    });
  }

  const prompt = `You are an assistant that answers questions about financial documents.
    
    ${historyContext}Current question: ${question}
    
    Use ONLY the context provided below to answer the current question.
    base your answer only on the financial context. Keep answer concise where possible.
    
    Context from financial documents:
    ${context}
    
    If the answer is not found in the context, say:
    "I don't know based on the provided financial documents."
    
    Answer the current question based on the rules above:
    `;

  const response = await groq.chat.completions.create({
    model: "llama-3.1-8b-instant",
    messages: [
      {
        role: "user",
        content: prompt,
      },
    ],
  });

  const reply = response.choices[0]?.message?.content;

  await saveHistory(conversationId, [...history, { question, answer: reply }]);
  return reply;
};