import os
from google.cloud import firestore
from google.oauth2 import service_account

private_key = os.environ.get("FIRESTORE_PRIVATE_KEY").replace("\\n", "\n")

credentials_dict = {
    "type": "service_account",
    "project_id": os.environ.get("FIRESTORE_PROJECT_ID"),
    "private_key": private_key,
    "client_email": os.environ.get("FIRESTORE_CLIENT_EMAIL"),
    "client_id": "ignored",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url": "ignored"
}

credentials = service_account.Credentials.from_service_account_info(credentials_dict)
db = firestore.Client(credentials=credentials, project=os.environ.get("FIRESTORE_PROJECT_ID"))
