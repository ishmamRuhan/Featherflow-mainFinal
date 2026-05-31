"""Community viewsets"""

from collections import Counter
from django.db.models import F
from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.permissions import IsAuthenticated
from featherflow_backend.apps.community.models import Post, PostLike, Comment
from featherflow_backend.apps.community.serializers import PostSerializer, CommentSerializer
from featherflow_backend.apps.community.permissions import IsAuthorOrAdmin
from featherflow_backend.utils.responses import APIResponse


class PostViewSet(viewsets.ModelViewSet):
    serializer_class = PostSerializer
    permission_classes = [IsAuthenticated, IsAuthorOrAdmin]

    def get_queryset(self):
        return Post.objects.filter(is_deleted=False).select_related('author').prefetch_related('likes')

    def get_serializer_context(self):
        return {**super().get_serializer_context(), 'request': self.request}

    def perform_create(self, serializer):
        serializer.save(author=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)

    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        Post.objects.filter(pk=instance.pk).update(view_count=F('view_count') + 1)
        instance.refresh_from_db(fields=['view_count'])
        return APIResponse.success(self.get_serializer(instance).data)

    @action(detail=True, methods=['post'])
    def like(self, request, pk=None):
        post = self.get_object()
        like, created = PostLike.objects.get_or_create(post=post, user=request.user)
        if not created:
            like.delete()
        return APIResponse.success({
            'liked': created,
            'like_count': post.likes.count(),
        })

    @action(detail=False, methods=['get'])
    def trending_tags(self, request):
        posts = Post.objects.filter(is_deleted=False).values_list('tags', flat=True)
        counter = Counter()
        for tag_list in posts:
            if isinstance(tag_list, list):
                counter.update(tag_list)
        top_tags = [{'tag': tag, 'count': count} for tag, count in counter.most_common(20)]
        return APIResponse.success(top_tags)


class CommentViewSet(viewsets.ModelViewSet):
    serializer_class = CommentSerializer
    permission_classes = [IsAuthenticated, IsAuthorOrAdmin]

    def get_queryset(self):
        return Comment.objects.filter(is_deleted=False).select_related('author', 'post')

    def perform_create(self, serializer):
        serializer.save(author=self.request.user, created_by=self.request.user)

    def perform_update(self, serializer):
        serializer.save(updated_by=self.request.user)
