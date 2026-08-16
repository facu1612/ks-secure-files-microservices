from fastapi import FastAPI
from api.v1 import routes
import logging

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(name)s | %(message)s",
)

logger = logging.getLogger(__name__)

app = FastAPI(
    docs_url="/file-manage/docs",
    openapi_url="/file-manage/openapi.json",
)

app.include_router(routes.router, prefix="/file-manage/api/v1")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8001)