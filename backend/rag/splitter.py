import logging
import time

from langchain_core.documents import Document
from langchain_text_splitters import RecursiveCharacterTextSplitter


logger = logging.getLogger(__name__)


def split_documents(documents: list[Document]) -> list[Document]:

    start = time.perf_counter()

    splitter = RecursiveCharacterTextSplitter(
        chunk_size=1000,
        chunk_overlap=150
    )

    chunks = splitter.split_documents(documents)

    for index, chunk in enumerate(chunks):
        chunk.metadata["chunk"] = index + 1

    logger.info(
        "DOCUMENT SPLITTING COMPLETED | documents=%s | "
        "chunks=%s | time=%.2f sec",
        len(documents),
        len(chunks),
        time.perf_counter() - start
    )

    return chunks

