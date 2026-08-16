from datetime import datetime
from pydantic import BaseModel

class FileMetadata(BaseModel):
    filename: str
    content_type: str | None = None
    size: int | None = None
    s3_key: str
    uploaded_by: str
    uploaded_at: datetime

class UploadResponse(BaseModel):
    message: str = "File uploaded successfully"
    file: FileMetadata


class DownloadResponse(BaseModel):
    filename: str
    download_url: str
    expires_in: int = 300


class FileListResponse(BaseModel):
    files: list[FileMetadata]



class PresignedUploadRequest(BaseModel):
    filename: str
    content_type: str


class PresignedUploadResponse(BaseModel):
    upload_url: str
    key: str
    expires_in: int