"""Community models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class Post(AuditedModel):
    author = models.ForeignKey(User, on_delete=models.CASCADE, related_name='posts')
    body = models.TextField()
    tags = models.JSONField(default=list)
    image_urls = models.JSONField(default=list)
    is_anonymous = models.BooleanField(default=False)
    is_pinned = models.BooleanField(default=False)
    is_official = models.BooleanField(default=False)
    view_count = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ['-is_pinned', '-created_at']
        indexes = [
            models.Index(fields=['author']),
            models.Index(fields=['-created_at']),
        ]

    def __str__(self):
        return f"Post by {self.author.email} at {self.created_at}"


class PostLike(models.Model):
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='likes')
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='post_likes')
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('post', 'user')
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.user.email} likes post #{self.post_id}"


class Comment(AuditedModel):
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='comments')
    author = models.ForeignKey(User, on_delete=models.CASCADE, related_name='comments')
    body = models.TextField()
    parent = models.ForeignKey('self', on_delete=models.CASCADE, null=True, blank=True, related_name='replies')

    class Meta:
        ordering = ['created_at']
        indexes = [
            models.Index(fields=['post', 'parent']),
        ]

    def __str__(self):
        return f"Comment by {self.author.email} on post #{self.post_id}"


class PostCategory(models.Model):
    name = models.CharField(max_length=100, unique=True)
    slug = models.SlugField(unique=True)

    class Meta:
        verbose_name_plural = 'Post Categories'
        ordering = ['name']

    def __str__(self):
        return self.name


class PostMedia(models.Model):
    MEDIA_TYPE_CHOICES = [('image', 'Image'), ('video', 'Video'), ('document', 'Document')]

    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='media', db_index=True)
    media_type = models.CharField(max_length=10, choices=MEDIA_TYPE_CHOICES)
    file_url = models.URLField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['id']

    def __str__(self):
        return f"{self.media_type} for post #{self.post_id}"


class Reaction(models.Model):
    REACTION_TYPE_CHOICES = [
        ('like', 'Like'), ('love', 'Love'), ('haha', 'Haha'),
        ('wow', 'Wow'), ('sad', 'Sad'), ('angry', 'Angry'),
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='reactions', db_index=True)
    target_type = models.CharField(max_length=50, db_index=True)
    target_id = models.BigIntegerField(db_index=True)
    reaction_type = models.CharField(max_length=10, choices=REACTION_TYPE_CHOICES, default='like')
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'target_type', 'target_id')

    def __str__(self):
        return f"{self.user.email} {self.reaction_type} on {self.target_type}#{self.target_id}"


class Hashtag(models.Model):
    tag = models.CharField(max_length=100, unique=True, db_index=True)
    post_count = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ['-post_count']

    def __str__(self):
        return f"#{self.tag}"


class PostHashtag(models.Model):
    post = models.ForeignKey(Post, on_delete=models.CASCADE, related_name='post_hashtags', db_index=True)
    hashtag = models.ForeignKey(Hashtag, on_delete=models.CASCADE, related_name='post_hashtags', db_index=True)

    class Meta:
        unique_together = ('post', 'hashtag')

    def __str__(self):
        return f"#{self.hashtag.tag} on post #{self.post_id}"


class UserFollow(models.Model):
    follower = models.ForeignKey(User, on_delete=models.CASCADE, related_name='following', db_index=True)
    following = models.ForeignKey(User, on_delete=models.CASCADE, related_name='followers', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('follower', 'following')

    def __str__(self):
        return f"{self.follower.email} → {self.following.email}"


class Bookmark(models.Model):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='bookmarks', db_index=True)
    target_type = models.CharField(max_length=50, db_index=True)
    target_id = models.BigIntegerField(db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'target_type', 'target_id')

    def __str__(self):
        return f"{self.user.email} bookmarked {self.target_type}#{self.target_id}"


class ContentReport(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('reviewed', 'Reviewed'), ('dismissed', 'Dismissed')]

    reporter = models.ForeignKey(User, on_delete=models.CASCADE, related_name='content_reports', db_index=True)
    target_type = models.CharField(max_length=50, db_index=True)
    target_id = models.BigIntegerField(db_index=True)
    reason = models.CharField(max_length=255)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    reviewed_by = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='reviewed_reports', db_index=True
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Report on {self.target_type}#{self.target_id} by {self.reporter.email}"


class Poll(models.Model):
    post = models.OneToOneField(Post, on_delete=models.CASCADE, related_name='poll', db_index=True)
    question = models.CharField(max_length=500)
    options = models.JSONField(default=list)
    total_votes = models.PositiveIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Poll: {self.question[:60]}"


class PollVote(models.Model):
    poll = models.ForeignKey(Poll, on_delete=models.CASCADE, related_name='votes', db_index=True)
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='poll_votes', db_index=True)
    option_index = models.PositiveSmallIntegerField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('poll', 'user')

    def __str__(self):
        return f"{self.user.email} voted option {self.option_index} on poll #{self.poll_id}"
