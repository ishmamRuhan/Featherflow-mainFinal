"""Research serializers"""

from rest_framework import serializers
from featherflow_backend.apps.research.models import (
    ResearcherProfile, ArticleCategory, Article, ArticleTag
)


class ResearcherProfileSerializer(serializers.ModelSerializer):
    user_email = serializers.CharField(source='user.email', read_only=True)

    class Meta:
        model = ResearcherProfile
        fields = [
            'id', 'user', 'user_email', 'institution', 'department', 'degree',
            'field_of_study', 'research_role', 'years_experience', 'created_at'
        ]
        read_only_fields = ['id', 'user', 'created_at']


class ArticleCategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = ArticleCategory
        fields = ['id', 'name', 'slug', 'color']


class ArticleTagSerializer(serializers.ModelSerializer):
    class Meta:
        model = ArticleTag
        fields = ['id', 'tag']


class ArticleSerializer(serializers.ModelSerializer):
    author_email = serializers.CharField(source='author.email', read_only=True)
    category_name = serializers.CharField(source='category.name', read_only=True)
    category_slug = serializers.CharField(source='category.slug', read_only=True)
    article_tags = ArticleTagSerializer(many=True, read_only=True)

    class Meta:
        model = Article
        fields = [
            'id', 'title', 'summary', 'body', 'category', 'category_name', 'category_slug',
            'author', 'author_email', 'author_role', 'source', 'published_at',
            'read_time_minutes', 'is_verified', 'is_featured', 'is_team_featherflow',
            'tags', 'view_count', 'article_tags', 'created_at'
        ]
        read_only_fields = ['id', 'author', 'view_count', 'created_at']
