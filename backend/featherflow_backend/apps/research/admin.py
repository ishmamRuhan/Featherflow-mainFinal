from django.contrib import admin
from featherflow_backend.apps.research.models import (
    ResearcherProfile, ArticleCategory, Article, ArticleTag
)


@admin.register(ResearcherProfile)
class ResearcherProfileAdmin(admin.ModelAdmin):
    list_display = ['user', 'institution', 'research_role', 'years_experience']
    list_filter = ['research_role']
    search_fields = ['user__email', 'institution']


@admin.register(ArticleCategory)
class ArticleCategoryAdmin(admin.ModelAdmin):
    list_display = ['name', 'slug', 'color']
    prepopulated_fields = {'slug': ('name',)}


class ArticleTagInline(admin.TabularInline):
    model = ArticleTag
    extra = 1


@admin.register(Article)
class ArticleAdmin(admin.ModelAdmin):
    list_display = ['title', 'author', 'category', 'is_verified', 'is_featured', 'view_count', 'published_at']
    list_filter = ['is_verified', 'is_featured', 'is_team_featherflow', 'author_role', 'category']
    search_fields = ['title', 'author__email']
    inlines = [ArticleTagInline]
