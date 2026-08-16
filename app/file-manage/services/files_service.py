from uuid import uuid4
from fastapi import HTTPException
import logging

logger = logging.getLogger(__name__)

from core.config import settings
from domain.models import (
    PresignedUploadRequest,
    PresignedUploadResponse,
    DownloadResponse,
    FileListResponse,
    FileMetadata,
)
from repository.s3_repository import S3Repository


ALLOWED_EXTENSIONS = {"pdf", "png", "jpg", "jpeg"}


class FileService:
    def __init__(self):
        self.repo = S3Repository()

    def _validate_extension(self, filename: str):
        if "." not in filename:
            raise HTTPException(
                status_code=400,
                detail="Invalid filename",
            )

        extension = filename.rsplit(".", 1)[-1].lower()

        if extension not in ALLOWED_EXTENSIONS:
            raise HTTPException(
                status_code=400,
                detail=f"File type .{extension} not allowed",
            )

    def create_upload_url(
        self,
        request: PresignedUploadRequest,
        user_id: str ,
    ) -> PresignedUploadResponse:
        logger.info(
            "Generating upload URL | user_id=%s | filename=%s | content_type=%s",
            user_id,
            request.filename,
            request.content_type,
        )
        self._validate_extension(request.filename)

        key = f"users/{user_id}/{uuid4()}-{request.filename}"

        upload_url = self.repo.generate_upload_url(
            key=key,
            content_type=request.content_type,
        )

        return PresignedUploadResponse(
            upload_url=upload_url,
            key=key,
            expires_in=settings.presigned_url_expiration,
        )

    def get_download_url(
        self,
        key: str,
        user_id: str ,
    ) -> DownloadResponse:
        logger.info(
            "Creating download URL | user_id=%s | key=%s",
            user_id,
            key,
        )
        
        self._validate_owner(key, user_id)

        download_url = self.repo.generate_download_url(key)

        return DownloadResponse(
            filename=key.split("/")[-1],
            download_url=download_url,
            expires_in=settings.presigned_url_expiration,
        )

    def list_files(
        self,
        user_id: str ,
    ) -> FileListResponse:
        
        prefix = f"users/{user_id}/"
        objects = self.repo.list_files(prefix)
        logger.info(
            "Listing files | user_id=%s | prefix=%s",
            user_id,
            prefix,
        )
        files = [
            FileMetadata(
                filename=obj["Key"].split("/")[-1],
                content_type=None,
                size=obj.get("Size"),
                s3_key=obj["Key"],
                uploaded_by=user_id,
                uploaded_at=obj["LastModified"],
            )
            for obj in objects
        ]

        return FileListResponse(files=files)

    def delete_file(
        self,
        key: str,
        user_id: str ,
    ) -> dict:
        logger.warning(
            "Deleting file | user_id=%s | key=%s",
            user_id,
            key,
        )
        self._validate_owner(key, user_id)
        self.repo.delete_file(key)

        return {
            "message": "File deleted successfully",
            "key": key,
        }

    def _validate_owner(self, key: str, user_id: str):
        expected_prefix = f"users/{user_id}/"

        if not key.startswith(expected_prefix):
            logger.warning(
                "Unauthorized file access attempt | user_id=%s | key=%s",
                user_id,
                key,
            )
            raise HTTPException(
                status_code=403,
                detail="You are not allowed to access this file",
            )