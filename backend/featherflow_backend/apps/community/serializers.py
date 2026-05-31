"""Community serializers"""

from rest_framework import serializers
from featherflow_backend.apps.community.models import Post, PostLike, Comment


class CommentSerializer(serializers.ModelSerializer):
    author_email = serializers.SerializerMethodField()
    reply_count = serializers.SerializerMethodField()

    class Meta:
        model = Comment
        fields = [
            'id', 'post', 'author', 'author_email', 'body', 'parent',
            'reply_count', 'created_at'
        ]
        read_only_fields = ['id', 'author', 'created_at']

    def get_author_email(self, obj):
        return obj.author.email

    def get_reply_count(self, obj):
        return obj.replies.filter(is_deleted=False).count()


class PostSerializer(serializers.ModelSerializer):
    author_email = serializers.SerializerMethodField()
    like_count = serializers.SerializerMethodField()
    comment_count = serializers.SerializerMethodField()
    is_liked = serializers.SerializerMethodField()

    class Meta:
        model = Post
        fields = [
            'id', 'author', 'author_email', 'body', 'tags', 'image_urls',
            'is_anonymous', 'is_pinned', 'is_official', 'view_count',
            'like_count', 'comment_count', 'is_liked', 'created_at'
        ]
        read_only_fields = ['id', 'author', 'view_count', 'created_at']

    def get_author_email(self, obj):
        if obj.is_anonymous:
            return 'Anonymous'
        return obj.author.email

    def get_like_count(self, obj):
        return obj.likes.count()

    def get_comment_count(self, obj):
        return obj.comments.filter(is_deleted=False).count()

    def get_is_liked(self, obj):
        request = self.context.get('request')
        if request and request.user.is_authenticated:
            return obj.likes.filter(user=request.user).exists()
        return False
