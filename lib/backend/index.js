import { PDFLoader } from "@langchain/community/document_loaders/fs/pdf";
import { RecursiveCharacterTextSplitter } from "@langchain/textsplitters";
import { HuggingFaceTransformersEmbeddings } from "@langchain/community/embeddings/huggingface_transformers";
import { QdrantVectorStore } from "@langchain/qdrant";
import * as dotenv from "dotenv";
import fetch from 'node-fetch';
import fs from 'fs';
import { promisify } from 'util';

const writeFile = promisify(fs.writeFile);
const unlink = promisify(fs.unlink);

dotenv.config();

export const indexPdf = async (pdfUrl) => {
  try {
    console.log(`Starting indexing for: ${pdfUrl}`);
    
    // Download PDF from URL
    const response = await fetch(pdfUrl);
    if (!response.ok) {
      throw new Error(`Failed to download PDF: ${response.statusText}`);
    }
    
    const buffer = await response.buffer();
    const tempFilePath = `./temp_${Date.now()}.pdf`;
    
    // Save to temporary file
    await writeFile(tempFilePath, buffer);
    
    // Load from temporary file
    const loader = new PDFLoader(tempFilePath);
    const rawDoc = await loader.load();
    
    // Clean up temporary file
    await unlink(tempFilePath);
    
    console.log("PDF downloaded and loaded successfully");

    const splitter = new RecursiveCharacterTextSplitter({
      chunkSize: 1000,
      chunkOverlap: 150,
    });

    const chunkedDocs = await splitter.splitDocuments(rawDoc);
    console.log(`Split PDF into ${chunkedDocs.length} chunks`);

    const embeddings = new HuggingFaceTransformersEmbeddings({
      model: "Xenova/all-MiniLM-L6-v2",
    });

    const vectorStore = await QdrantVectorStore.fromDocuments(
      chunkedDocs,
      embeddings,
      {
        url: process.env.QDRANT_ENDPOINT,
        apiKey: process.env.QDRANT_API_KEY,
        collectionName: "finchat",
      },
    );

    console.log("✅ PDF indexed successfully!");
    return { success: true, message: "PDF indexed successfully!" };
  } catch (error) {
    console.error("❌ Error during indexing:", error);
    return { success: false, error: error.message };
  }
};

// For CLI usage if needed
if (process.argv[1].includes('index.js') && process.argv[2]) {
  indexPdf(process.argv[2]);
}