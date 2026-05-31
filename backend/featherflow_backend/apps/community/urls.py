"""Community URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.community.views import PostViewSet, CommentViewSet

router = DefaultRouter()
router.register(r'posts', PostViewSet, basename='post')
router.register(r'comments', CommentViewSet, basename='comment')

app_name = 'community'

urlpatterns = [
    path('', include(router.urls)),
]
