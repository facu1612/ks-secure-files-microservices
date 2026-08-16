from fastapi import APIRouter, Depends

from domain.models import PresignedUploadRequest
from services.files_service import FileService
from auth.cognito_auth import get_current_user

router = APIRouter(tags=["Files"])

service = FileService()


@router.get("/health")
async def root():
    return {"status_code": 200}


@router.post("/upload-url")
def create_upload_url(
    request: PresignedUploadRequest,
    current_user: dict = Depends(get_current_user),
):
    return service.create_upload_url(
        request=request,
        user_id=current_user["user_id"],
    )


@router.get("/")
def list_files(
    current_user: dict = Depends(get_current_user),
):
    return service.list_files(
        user_id=current_user["user_id"],
    )


@router.get("/download-url")
def get_download_url(
    key: str,
    current_user: dict = Depends(get_current_user),
):
    return service.get_download_url(
        key=key,
        user_id=current_user["user_id"],
    )


@router.delete("/")
def delete_file(
    key: str,
    current_user: dict = Depends(get_current_user),
):
    return service.delete_file(
        key=key,
        user_id=current_user["user_id"],
    )