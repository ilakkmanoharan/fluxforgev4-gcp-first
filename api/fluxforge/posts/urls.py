# posts/urls.py
from django.urls import path
from .views import test_firestore

urlpatterns = [
    path('test-firestore/', test_firestore, name='test_firestore'),
]
