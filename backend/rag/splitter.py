from langchain_core.documents import Document
from langchain_text_splitters import RecursiveCharacterTextSplitter


# Tables longer than this are split by rows, repeating the header in each part.
MAX_TABLE_CHARS = 2500


def split_table(table: Document) -> list[Document]:

    text = table.page_content

    if len(text) <= MAX_TABLE_CHARS:
        return [table]

    lines = text.split("\n")
    header, rows = lines[:2], lines[2:]
    header_size = len("\n".join(header))

    groups = []
    current = []
    size = header_size

    for row in rows:
        if current and size + len(row) + 1 > MAX_TABLE_CHARS:
            groups.append(current)
            current = []
            size = header_size

        current.append(row)
        size += len(row) + 1

    if current:
        groups.append(current)

    return [
        Document(
            page_content="\n".join(header + group),
            metadata=dict(table.metadata)
        )
        for group in groups
    ]


def split_documents(documents: list[Document]) -> list[Document]:

    splitter = RecursiveCharacterTextSplitter(
        chunk_size=1000,
        chunk_overlap=150
    )

    chunks = []

    for document in documents:
        if document.metadata.get("kind") == "table":
            # Keep tables whole so rows stay with their column headers
            chunks += split_table(document)
        else:
            chunks += splitter.split_documents([document])

    for index, chunk in enumerate(chunks):
        chunk.metadata["chunk"] = index + 1

    return chunks
