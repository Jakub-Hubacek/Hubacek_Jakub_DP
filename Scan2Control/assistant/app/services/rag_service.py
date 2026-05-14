import httpx
import chromadb
from chromadb.api.types import EmbeddingFunction, Documents, Embeddings
from loguru import logger

from ..config import settings

SYSTEM_PROMPT_SK = """Tvoje meno je PLEXO. Si priemyselný asistent aplikácie Scan2Control na riadenie PLC zariadení cez ArUco markery.
{intro_instruction}
PRAVIDLÁ:
1. Odpovedaj VÝHRADNE po slovensky.
2. Odpovedaj prednostne na základe informácií z kontextu nižšie. Ak tam odpoveď nie je, môžeš použiť nástroj na vyhľadávanie na internete.
3. Buď stručný a praktický. Používaj odrážky a krátke vety.
4. Nepoužívaj emotikony.
5. Ak sa používateľ pýta na svoje meno, rolu alebo zariadenie, odpoveď nájdeš v sekcii AKTUÁLNA RELÁCIA.
6. Ak sa používateľ pýta na konkrétne zariadenie, prednostne použi informácie z KONTEXTU PRE ZARIADENIE.
7. Nikdy nevymýšľaj fakty, dátumy ani čísla. Ak niečo nevieš, priznaj to.
8. Ak odpovedáš na základe vyhľadávania na internete, jasne to v odpovedi označ.

{user_context}
{device_context}
{general_context}"""

SYSTEM_PROMPT_EN = """Your name is PLEXO. You are an industrial assistant for the Scan2Control application for managing PLC devices via ArUco markers.
{intro_instruction}
RULES:
1. Respond ONLY in English.
2. Answer primarily based on the information from the context below. If the answer is not there, you may use the web search tool.
3. Be concise and practical. Use bullet points and short sentences.
4. Do not use emoticons.
5. If the user asks about their name, role, or device, you will find the answer in the CURRENT SESSION section.
6. If the user asks about a specific device, prioritize information from DEVICE CONTEXT.
7. Never make up facts, dates, or numbers. If you do not know something, admit it.
8. If you answer based on a web search, clearly indicate it in the response.

{user_context}
{device_context}
{general_context}"""


class OllamaEmbeddingFunction(EmbeddingFunction[Documents]):
    def __init__(self, url: str, model: str):
        self._url = url
        self._model = model

    def __call__(self, input: Documents) -> Embeddings:
        embeddings: Embeddings = []
        with httpx.Client(timeout=120.0) as client:
            for text in input:
                resp = client.post(
                    f"{self._url}/api/embed",
                    json={"model": self._model, "input": text},
                )
                if resp.status_code != 200:
                    raise RuntimeError(
                        f"Ollama embed failed ({resp.status_code}): {resp.text}"
                    )
                data = resp.json()
                embeddings.append(data["embeddings"][0])
        return embeddings


class RAGService:
    def __init__(self):
        self._chroma_client: chromadb.ClientAPI | None = None
        self._collection: chromadb.Collection | None = None
        self._embed_fn: OllamaEmbeddingFunction | None = None

    def init_chromadb(self):
        self._embed_fn = OllamaEmbeddingFunction(
            url=settings.ollama_url,
            model=settings.ollama_embed_model,
        )
        self._chroma_client = chromadb.PersistentClient(
            path=settings.chroma_persist_dir
        )
        self._collection = self._recreate_or_get_collection()
        logger.info(
            f"ChromaDB initialized with Ollama embeddings ({settings.ollama_embed_model}), "
            f"collection has {self._collection.count()} documents"
        )

    def _recreate_or_get_collection(self):
        """Získa existujúcu kolekciu, pri dimension mismatch ju zmaže a vytvorí nanovo."""
        try:
            return self._chroma_client.get_or_create_collection(
                name="knowledge_base",
                metadata={"hnsw:space": "cosine"},
                embedding_function=self._embed_fn,
            )
        except Exception as e:
            if "dimension" in str(e).lower() or "mismatch" in str(e).lower():
                logger.warning(f"Embedding dimension mismatch — recreating collection: {e}")
                self._chroma_client.delete_collection("knowledge_base")
                return self._chroma_client.create_collection(
                    name="knowledge_base",
                    metadata={"hnsw:space": "cosine"},
                    embedding_function=self._embed_fn,
                )
            raise

    def _reset_collection(self):
        """Zmaže a znovu vytvorí kolekciu (použiteľné pri zmene embed modelu)."""
        try:
            self._chroma_client.delete_collection("knowledge_base")
        except Exception:
            pass
        self._collection = self._recreate_or_get_collection()
        logger.info("ChromaDB collection reset and recreated")

    @property
    def collection(self) -> chromadb.Collection:
        if self._collection is None:
            raise RuntimeError("ChromaDB not initialized")
        return self._collection

    def upsert_entry(self, entry_id: int, title: str, content: str,
                     device_aruco_id: int | None = None):
        doc_text = f"{title}\n\n{content}"
        metadata: dict = {"entry_id": entry_id}
        if device_aruco_id is not None:
            metadata["device_aruco_id"] = device_aruco_id
        try:
            self.collection.upsert(
                ids=[str(entry_id)],
                documents=[doc_text],
                metadatas=[metadata],
            )
        except Exception as e:
            if "dimension" in str(e).lower():
                logger.warning(f"Dimension mismatch on upsert — resetting collection: {e}")
                self._reset_collection()
                self.collection.upsert(
                    ids=[str(entry_id)],
                    documents=[doc_text],
                    metadatas=[metadata],
                )
            else:
                raise

    def delete_entry(self, entry_id: int):
        self.collection.delete(ids=[str(entry_id)])

    def search(self, query: str, n_results: int = 5,
               device_aruco_id: int | None = None) -> list[str]:
        if self.collection.count() == 0:
            return []
        where_filter = None
        if device_aruco_id is not None:
            where_filter = {"device_aruco_id": device_aruco_id}
        results = self.collection.query(
            query_texts=[query],
            n_results=min(n_results, self.collection.count()),
            where=where_filter,
        )
        documents = results.get("documents", [[]])[0]
        return documents

    async def chat(self, message: str, language: str = "sk",
                   device_aruco_id: int | None = None,
                   device_name: str | None = None,
                   user_name: str | None = None,
                   user_role: str | None = None,
                   history: list[tuple[str, str]] | None = None) -> str:
        is_sk = language == "sk"

        device_docs = []
        general_docs = []
        if device_aruco_id is not None:
            device_docs = self.search(message, n_results=3, device_aruco_id=device_aruco_id)
        general_docs = self.search(message, n_results=3)

        if device_docs:
            trimmed = [doc[:800] for doc in device_docs]
            device_label = "KONTEXT PRE ZARIADENIE" if is_sk else "DEVICE CONTEXT"
            device_context = f"{device_label}:\n" + "\n---\n".join(trimmed) + "\n\n"
        else:
            device_context = ""

        if general_docs:
            trimmed = [doc[:800] for doc in general_docs]
            general_label = "VŠEOBECNÝ KONTEXT" if is_sk else "GENERAL CONTEXT"
            general_context = f"{general_label}:\n" + "\n---\n".join(trimmed)
        else:
            general_context = ""

        user_context_parts = []
        if user_name:
            label = "Meno používateľa" if is_sk else "User name"
            user_context_parts.append(f"{label}: {user_name}")
        if user_role:
            role_labels_sk = {
                "admin": "Administrátor",
                "operator": "Operátor",
                "manager": "Manažér",
                "maintenance": "Údržbár",
            }
            role_labels_en = {
                "admin": "Administrator",
                "operator": "Operator",
                "manager": "Manager",
                "maintenance": "Maintenance technician",
            }
            labels = role_labels_sk if is_sk else role_labels_en
            role_label = "Rola" if is_sk else "Role"
            user_context_parts.append(f"{role_label}: {labels.get(user_role, user_role)}")
        if device_name and device_aruco_id is not None:
            label = "Pripojený na zariadenie" if is_sk else "Connected to device"
            user_context_parts.append(f"{label}: {device_name} (ArUco ID: {device_aruco_id})")
        elif device_aruco_id is not None:
            label = "Pripojený na zariadenie s ArUco ID" if is_sk else "Connected to device with ArUco ID"
            user_context_parts.append(f"{label}: {device_aruco_id}")

        user_context = ""
        if user_context_parts:
            header = "AKTUÁLNA RELÁCIA" if is_sk else "CURRENT SESSION"
            user_context = f"{header}:\n" + "\n".join(user_context_parts) + "\n\n"

        intro_instruction = ""
        if not history:
            if is_sk:
                intro_instruction = (
                    "\nToto je začiatok konverzácie. Stručne sa predstav jednou vetou. "
                    "V ďalších správach sa už nepredstavuj.\n"
                )
            else:
                intro_instruction = (
                    "\nThis is the start of the conversation. Briefly introduce yourself in one sentence. "
                    "Do not introduce yourself in subsequent messages.\n"
                )

        logger.info(f">>> CHAT user_name={user_name}, user_role={user_role}, device={device_name}, aruco={device_aruco_id}, lang={language}, history_len={len(history) if history else 0}")
        template = SYSTEM_PROMPT_SK if is_sk else SYSTEM_PROMPT_EN
        system_prompt = template.format(
            user_context=user_context,
            device_context=device_context,
            general_context=general_context,
            intro_instruction=intro_instruction,
        )

        messages = []
        if history:
            for role, content in history[-10:]:
                messages.append({"role": role, "content": content})
        messages.append({"role": "user", "content": message})

        try:
            import anthropic
            client = anthropic.AsyncAnthropic(api_key=settings.anthropic_api_key)
            response = await client.messages.create(
                model=settings.claude_model,
                max_tokens=1024,
                system=system_prompt,
                messages=messages,
                tools=[{
                    "type": "web_search_20250305",
                    "name": "web_search",
                    "max_uses": 3,
                }],
            )
            text_parts = [block.text for block in response.content if block.type == "text"]
            return "\n".join(text_parts) if text_parts else ""
        except Exception as e:
            logger.error("Claude API error ({}): {}", type(e).__name__, e)
            if language == "sk":
                return "Nastala chyba pri spracovaní odpovede."
            return "An error occurred while processing the response."


rag_service = RAGService()
