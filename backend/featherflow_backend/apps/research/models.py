"""Research models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class ResearcherProfile(AuditedModel):
    RESEARCH_ROLE_CHOICES = [
        ('Nutrition', 'Nutrition'),
        ('Disease', 'Disease'),
        ('Genetics', 'Genetics'),
        ('Welfare', 'Welfare'),
        ('Growth', 'Growth'),
        ('Economics', 'Economics'),
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='researcher_profile')
    institution = models.CharField(max_length=255, blank=True)
    department = models.CharField(max_length=255, blank=True)
    degree = models.CharField(max_length=100, blank=True)
    field_of_study = models.CharField(max_length=255, blank=True)
    research_role = models.CharField(max_length=20, choices=RESEARCH_ROLE_CHOICES, blank=True)
    years_experience = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.user.email} — {self.research_role}"


class ArticleCategory(models.Model):
    name = models.CharField(max_length=100, unique=True)
    slug = models.SlugField(unique=True)
    color = models.CharField(max_length=7, default='#000000')

    class Meta:
        ordering = ['name']
        verbose_name_plural = 'Article Categories'

    def __str__(self):
        return self.name


class Article(AuditedModel):
    AUTHOR_ROLE_CHOICES = [
        ('researcher', 'Researcher'),
        ('official', 'Official'),
        ('team', 'Team Featherflow'),
    ]

    title = models.CharField(max_length=500)
    summary = models.TextField(blank=True)
    body = models.TextField()
    category = models.ForeignKey(ArticleCategory, on_delete=models.SET_NULL, null=True, related_name='articles')
    author = models.ForeignKey(User, on_delete=models.CASCADE, related_name='articles')
    author_role = models.CharField(max_length=15, choices=AUTHOR_ROLE_CHOICES, default='researcher')
    source = models.CharField(max_length=500, blank=True)
    published_at = models.DateTimeField(null=True, blank=True)
    read_time_minutes = models.PositiveIntegerField(default=5)
    is_verified = models.BooleanField(default=False)
    is_featured = models.BooleanField(default=False)
    is_team_featherflow = models.BooleanField(default=False)
    tags = models.JSONField(default=list)
    view_count = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ['-published_at', '-created_at']
        indexes = [
            models.Index(fields=['author']),
            models.Index(fields=['category']),
            models.Index(fields=['-view_count']),
            models.Index(fields=['is_featured']),
        ]

    def __str__(self):
        return self.title


class ArticleTag(models.Model):
    article = models.ForeignKey(Article, on_delete=models.CASCADE, related_name='article_tags')
    tag = models.CharField(max_length=100, db_index=True)

    class Meta:
        unique_together = ('article', 'tag')
        ordering = ['tag']

    def __str__(self):
        return f"{self.tag} — {self.article.title[:40]}"


class ArticleVersion(models.Model):
    article = models.ForeignKey(Article, on_delete=models.CASCADE, related_name='versions', db_index=True)
    version_number = models.PositiveIntegerField()
    title = models.CharField(max_length=500)
    body = models.TextField()
    changed_by = models.ForeignKey(User, on_delete=models.SET_NULL, null=True, related_name='article_versions', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('article', 'version_number')
        ordering = ['article', '-version_number']

    def __str__(self):
        return f"{self.article.title[:40]} — v{self.version_number}"


class ArticleCoAuthor(models.Model):
    article = models.ForeignKey(Article, on_delete=models.CASCADE, related_name='co_authors', db_index=True)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='co_authored_articles', db_index=True)
    role = models.CharField(max_length=100, blank=True)
    added_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('article', 'user')

    def __str__(self):
        return f"{self.user.email} co-author of {self.article.title[:40]}"


class PaperReview(models.Model):
    DECISION_CHOICES = [
        ('accepted', 'Accepted'), ('minor_revision', 'Minor Revision'),
        ('major_revision', 'Major Revision'), ('rejected', 'Rejected'),
    ]

    article = models.ForeignKey(Article, on_delete=models.CASCADE, related_name='reviews', db_index=True)
    reviewer = models.ForeignKey(User, on_delete=models.CASCADE, related_name='paper_reviews', db_index=True)
    decision = models.CharField(max_length=20, choices=DECISION_CHOICES, db_index=True)
    comments = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('article', 'reviewer')
        ordering = ['-created_at']

    def __str__(self):
        return f"Review of {self.article.title[:40]} — {self.decision}"
