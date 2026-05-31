from django.contrib import admin
from featherflow_backend.apps.community.models import Post, PostLike, Comment


@admin.register(Post)
class PostAdmin(admin.ModelAdmin):
    list_display = ['author', 'is_anonymous', 'is_pinned', 'is_official', 'view_count', 'created_at']
    list_filter = ['is_anonymous', 'is_pinned', 'is_official']
    search_fields = ['author__email', 'body']


@admin.register(PostLike)
class PostLikeAdmin(admin.ModelAdmin):
    list_display = ['post', 'user', 'created_at']
    search_fields = ['user__email']


@admin.register(Comment)
class CommentAdmin(admin.ModelAdmin):
    list_display = ['author', 'post', 'parent', 'created_at']
    search_fields = ['author__email', 'body']
