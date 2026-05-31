"""Research URLs"""

from django.urls import path, include
from rest_framework.routers import DefaultRouter
from featherflow_backend.apps.research.views import (
    ResearcherProfileViewSet, ArticleCategoryViewSet, ArticleViewSet
)

router = DefaultRouter()
router.register(r'profiles', ResearcherProfileViewSet, basename='researcher-profile')
router.register(r'categories', ArticleCategoryViewSet, basename='article-category')
router.register(r'articles', ArticleViewSet, basename='article')

app_name = 'research'

urlpatterns = [
    path('', include(router.urls)),
]
