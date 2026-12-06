
import os
from hashlib import sha256
from pathlib import Path, PureWindowsPath
from dotenv import load_dotenv

from .embeddings import create_embeddings, embedding_model_name
from .loaders import load_document
from .retriever import Retriever
from .splitter import split_documents


if __package__ == "rag":
    from services.llm import NO_ANSWER, generate_answer, rewrite_question
else:
    from ..services.llm import NO_ANSWER, generate_answer, rewrite_question


class RAGPipeline:
    """Construct with the authenticated user's database ID on the server."""

    def __init__(self, user_id: int):
        load_dotenv()

        model = embedding_model_name()

        default_dir = Path.home() / ".novachat" / "chroma"
        directory = os.getenv("RAG_CHROMA_DIR", str(default_dir))

        self.retriever = Retriever(
            directory,
            user_id,
            model,
            create_embeddings(model)
        )

    def ingest(self, filename: str, data: bytes) -> dict:
        pages = load_document(filename, data)
        chunks = split_documents(pages)

        name = PureWindowsPath(filename).name.encode("utf-8")
        document_id = sha256(name + b"\x00" + data).hexdigest()

        self.retriever.index(document_id, chunks)

        return {"document_id": document_id, "chunks": len(chunks)}

    def ask(
        self,
        question: str,
        *,
        document_id: str | None = None,
        k: int = 8,
        history: list[dict] | None = None
    ) -> dict:

        # Step 1: Make follow-up questions searchable on their own
        search_query = rewrite_question(question, history)

        # Step 2: Retrieve relevant passages
        passages = self.retriever.search(
            search_query,
            k,
            document_id
        )

        # Step 3: Generate answer using Gemini
        result = generate_answer(question, passages, history)

        return result

