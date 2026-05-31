"""Research viewsets"""

from django.db.models import F
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated, AllowAny
from featherflow_backend.apps.research.models import (
    ResearcherProfile, ArticleCategory, Article, ArticleTag
)
from featherflow_backend.apps.research.serializers import (
    ResearcherProfileSerializer, ArticleCategorySerializer,
    ArticleSerializer, ArticleTagSerializer
)
from featherflow_backend.apps.research.permissions import IsResearcherOrAdmin
from featherflow_backend.utils.responses import APIResponse


class ResearcherProfileViewSet(viewsets.ModelViewSet):
    serializer_class = ResearcherProfileSerializer
    permission_classes = [IsAuthenticated, IsResearcherOrAdmin]

    def get_queryset(self):
        user = self.request.user
        if user.role == 'admin':
            return ResearcherProfile.objects.filter(is_deleted=False).select_related('user')
        return ResearcherProfile.objects.filter(user=user, is_deleted=False)

    def perform_create(self, serializer):
        serializer.save(user=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)


class ArticleCategoryViewSet(viewsets.ModelViewSet):
    serializer_class = ArticleCategorySerializer
    queryset = ArticleCategory.objects.all()

    def get_permissions(self):
        if self.action in ('list', 'retrieve'):
            return [AllowAny()]
        return [IsAuthenticated(), IsResearcherOrAdmin()]


class ArticleViewSet(viewsets.ModelViewSet):
    serializer_class = ArticleSerializer

    def get_permissions(self):
        if self.action in ('list', 'retrieve', 'view'):
            return [AllowAny()]
        return [IsAuthenticated(), IsResearcherOrAdmin()]

    def get_queryset(self):
        qs = Article.objects.filter(is_deleted=False).select_related('author', 'category').prefetch_related('article_tags')

        category = self.request.query_params.get('category')
        if category:
            qs = qs.filter(category__slug=category)

        tag = self.request.query_params.get('tag')
        if tag:
            qs = qs.filter(article_tags__tag=tag)

        sort = self.request.query_params.get('sort', 'latest')
        if sort == 'trending':
            qs = qs.order_by('-view_count', '-published_at')
        else:
            qs = qs.order_by('-published_at', '-created_at')

        return qs

    def perform_create(self, serializer):
        serializer.save(author=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    @action(detail=True, methods=['post'])
    def view(self, request, pk=None):
        Article.objects.filter(pk=pk).update(view_count=F('view_count') + 1)
        return APIResponse.success(None, 'View recorded')
