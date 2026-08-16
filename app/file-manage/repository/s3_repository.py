import boto3
from botocore.exceptions import ClientError, NoCredentialsError, ProfileNotFound
from fastapi import HTTPException

from core.config import settings
import logging

logger = logging.getLogger(__name__)


class S3Repository:
    def __init__(self):
        try:
            if settings.aws_profile:
                session = boto3.Session(profile_name=settings.aws_profile)
            else:
                session = boto3.Session()

            self.client = session.client(
                "s3",
                region_name=settings.aws_region,
            )
            self.bucket = settings.aws_bucket

        except ProfileNotFound:
            raise HTTPException(
                status_code=500,
                detail=f"AWS profile '{settings.aws_profile}' not found",
            )
        except NoCredentialsError:
            raise HTTPException(
                status_code=500,
                detail="AWS credentials not found",
            )

    def generate_upload_url(self, key: str, content_type: str):
        try:
            return self.client.generate_presigned_url(
                "put_object",
                Params={
                    "Bucket": self.bucket,
                    "Key": key,
                    "ContentType": content_type,
                },
                ExpiresIn=settings.presigned_url_expiration,
            )
        except ClientError as e:
            raise HTTPException(
                status_code=500,
                detail=f"Error generating upload URL: {str(e)}",
            )

    def generate_download_url(self, key: str):
        try:
            return self.client.generate_presigned_url(
                "get_object",
                Params={
                    "Bucket": self.bucket,
                    "Key": key,
                },
                ExpiresIn=settings.presigned_url_expiration,
            )
        except ClientError as e:
            raise HTTPException(
                status_code=500,
                detail=f"Error generating download URL: {str(e)}",
            )

    def list_files(self, prefix: str):
        try:
            response = self.client.list_objects_v2(
                Bucket=self.bucket,
                Prefix=prefix,
            )
            return response.get("Contents", [])
        except ClientError as e:
            raise HTTPException(
                status_code=500,
                detail=f"Error listing files: {str(e)}",
            )

    def delete_file(self, key: str):
        try:
            self.client.delete_object(
                Bucket=self.bucket,
                Key=key,
            )
        except ClientError as e:
            raise HTTPException(
                status_code=500,
                detail=f"Error deleting file: {str(e)}",
            )