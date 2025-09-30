# posts/views.py
from django.http import JsonResponse
from .firestore_client import db  # make sure firestore_client.py is importable

def test_firestore(request):
    try:
        doc_ref = db.collection("testCollection").document("testDoc")
        doc_ref.set({"message": "Hello from Django Firestore!"})
        doc = doc_ref.get()
        return JsonResponse({"data": doc.to_dict()})
    except Exception as e:
        return JsonResponse({"error": str(e)}, status=500)
