"""Core app models - Base classes with common fields"""

import uuid
from django.db import models
from django.utils import timezone
from django.contrib.auth import get_user_model


class TimestampedModel(models.Model):
    """Base model with created_at and updated_at timestamps"""
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    created_at = models.DateTimeField(auto_now_add=True, db_index=True)
    updated_at = models.DateTimeField(auto_now=True, db_index=True)
    
    class Meta:
        abstract = True
        ordering = ['-created_at']


class SoftDeleteModel(TimestampedModel):
    """Base model with soft delete capability"""
    
    is_deleted = models.BooleanField(default=False, db_index=True)
    deleted_at = models.DateTimeField(null=True, blank=True)
    
    class Meta:
        abstract = True
    
    def soft_delete(self):
        """Soft delete the instance"""
        self.is_deleted = True
        self.deleted_at = timezone.now()
        self.save()
    
    def restore(self):
        """Restore a soft-deleted instance"""
        self.is_deleted = False
        self.deleted_at = None
        self.save()
    
    @classmethod
    def active_objects(cls):
        """Get only non-deleted objects"""
        return cls.objects.filter(is_deleted=False)


class StatusChoices(models.TextChoices):
    """Common status choices"""
    ACTIVE = 'active', 'Active'
    INACTIVE = 'inactive', 'Inactive'
    PENDING = 'pending', 'Pending'
    COMPLETED = 'completed', 'Completed'
    CANCELLED = 'cancelled', 'Cancelled'
    DRAFT = 'draft', 'Draft'


class AuditedModel(SoftDeleteModel):
    """Base model with audit tracking"""

    created_by = models.ForeignKey(
        'auth_app.User',
        on_delete=models.PROTECT,
        related_name='%(class)s_created',
        null=True,
        blank=True,
    )
    updated_by = models.ForeignKey(
        'auth_app.User',
        on_delete=models.PROTECT,
        related_name='%(class)s_updated',
        null=True,
        blank=True,
    )

    class Meta:
        abstract = True


# ---------------------------------------------------------------------------
# AI Chatbot System
# ---------------------------------------------------------------------------

class ChatbotSession(models.Model):
    SESSION_TYPE_CHOICES = [
        ('disease_inquiry', 'Disease Inquiry'), ('general', 'General'),
        ('scan_followup', 'Scan Follow-up'),
    ]
    STATUS_CHOICES = [('active', 'Active'), ('closed', 'Closed')]

    user = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='chatbot_sessions', db_index=True)
    related_scan = models.ForeignKey(
        'disease_detection.DiseaseScan', on_delete=models.SET_NULL,
        null=True, blank=True, related_name='chatbot_sessions', db_index=True
    )
    session_type = models.CharField(max_length=20, choices=SESSION_TYPE_CHOICES, default='general', db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active', db_index=True)
    session_summary = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Session {self.id} — {self.user_id} ({self.status})"


class KnowledgeBaseArticle(models.Model):
    title = models.CharField(max_length=500)
    content = models.TextField()
    # VECTOR type (pgvector) — store as JSON until pgvector is installed
    embedding = models.JSONField(null=True, blank=True)
    category = models.CharField(max_length=100, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['category', 'title']

    def __str__(self):
        return self.title


class FirestoreSyncLog(models.Model):
    session = models.OneToOneField(
        ChatbotSession, on_delete=models.CASCADE, related_name='sync_log', db_index=True
    )
    last_synced_at = models.DateTimeField(null=True, blank=True)
    message_count_synced = models.PositiveIntegerField(default=0)

    def __str__(self):
        return f"Sync log for session #{self.session_id}"


# ---------------------------------------------------------------------------
# Admin & Audit
# ---------------------------------------------------------------------------

class AuditLog(models.Model):
    admin = models.ForeignKey(
        'auth_app.User', on_delete=models.SET_NULL, null=True, blank=True,
        related_name='audit_logs', db_index=True
    )
    action = models.CharField(max_length=100, db_index=True)
    target_type = models.CharField(max_length=100, db_index=True)
    target_id = models.CharField(max_length=100, blank=True, db_index=True)
    old_value = models.JSONField(null=True, blank=True)
    new_value = models.JSONField(null=True, blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.action} on {self.target_type}#{self.target_id}"


class SupportTicket(models.Model):
    PRIORITY_CHOICES = [('low', 'Low'), ('medium', 'Medium'), ('high', 'High'), ('urgent', 'Urgent')]
    STATUS_CHOICES = [('open', 'Open'), ('in_progress', 'In Progress'), ('resolved', 'Resolved'), ('closed', 'Closed')]

    ticket_ref = models.CharField(max_length=50, unique=True, db_index=True)
    user = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='support_tickets', db_index=True)
    assigned_to = models.ForeignKey(
        'auth_app.User', on_delete=models.SET_NULL, null=True, blank=True,
        related_name='assigned_tickets', db_index=True
    )
    category = models.CharField(max_length=100, db_index=True)
    subject = models.CharField(max_length=500)
    priority = models.CharField(max_length=10, choices=PRIORITY_CHOICES, default='medium', db_index=True)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='open', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"[{self.ticket_ref}] {self.subject}"


class SystemAlert(models.Model):
    SEVERITY_CHOICES = [('info', 'Info'), ('warning', 'Warning'), ('critical', 'Critical')]
    STATUS_CHOICES = [('active', 'Active'), ('resolved', 'Resolved'), ('dismissed', 'Dismissed')]

    alert_type = models.CharField(max_length=100, db_index=True)
    message = models.TextField()
    severity = models.CharField(max_length=10, choices=SEVERITY_CHOICES, default='info', db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active', db_index=True)
    resolved_by = models.ForeignKey(
        'auth_app.User', on_delete=models.SET_NULL, null=True, blank=True,
        related_name='resolved_alerts', db_index=True
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"[{self.severity.upper()}] {self.alert_type}"


class UserSuspension(models.Model):
    SUSPENSION_TYPE_CHOICES = [('temporary', 'Temporary'), ('permanent', 'Permanent')]
    STATUS_CHOICES = [('active', 'Active'), ('lifted', 'Lifted'), ('expired', 'Expired')]

    user = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='suspensions', db_index=True)
    suspended_by = models.ForeignKey(
        'auth_app.User', on_delete=models.SET_NULL, null=True, blank=True,
        related_name='suspensions_issued', db_index=True
    )
    reason = models.TextField()
    suspension_type = models.CharField(max_length=10, choices=SUSPENSION_TYPE_CHOICES, default='temporary')
    start_date = models.DateTimeField(db_index=True)
    end_date = models.DateTimeField(null=True, blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-start_date']

    def __str__(self):
        return f"Suspension of {self.user_id} ({self.status})"


class RefundRequest(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('approved', 'Approved'), ('rejected', 'Rejected'), ('processed', 'Processed')]

    transaction = models.ForeignKey(
        'subscription.PaymentTransaction', on_delete=models.PROTECT,
        related_name='refund_requests', db_index=True
    )
    user = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='refund_requests', db_index=True)
    amount = models.DecimalField(max_digits=14, decimal_places=2)
    reason = models.TextField()
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    processed_by = models.ForeignKey(
        'auth_app.User', on_delete=models.SET_NULL, null=True, blank=True,
        related_name='processed_refunds', db_index=True
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"Refund {self.amount} for user {self.user_id} ({self.status})"


class SuspiciousActivity(models.Model):
    RISK_LEVEL_CHOICES = [('low', 'Low'), ('medium', 'Medium'), ('high', 'High')]
    STATUS_CHOICES = [('open', 'Open'), ('under_review', 'Under Review'), ('resolved', 'Resolved')]

    user = models.ForeignKey(
        'auth_app.User', on_delete=models.CASCADE, related_name='suspicious_activities', db_index=True
    )
    activity_type = models.CharField(max_length=100, db_index=True)
    description = models.TextField()
    risk_level = models.CharField(max_length=10, choices=RISK_LEVEL_CHOICES, default='medium', db_index=True)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='open', db_index=True)
    investigated_by = models.ForeignKey(
        'auth_app.User', on_delete=models.SET_NULL, null=True, blank=True,
        related_name='investigations', db_index=True
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']
        verbose_name_plural = 'Suspicious Activities'

    def __str__(self):
        return f"{self.activity_type} — user {self.user_id} ({self.risk_level})"


# ---------------------------------------------------------------------------
# Messaging & Alerts
# ---------------------------------------------------------------------------

class Conversation(models.Model):
    CONVERSATION_TYPE_CHOICES = [
        ('direct', 'Direct'), ('group', 'Group'), ('support', 'Support')
    ]

    conversation_type = models.CharField(max_length=10, choices=CONVERSATION_TYPE_CHOICES, default='direct', db_index=True)
    title = models.CharField(max_length=255, blank=True)
    last_message_at = models.DateTimeField(null=True, blank=True, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-last_message_at']

    def __str__(self):
        return f"Conversation #{self.id} ({self.conversation_type})"


class ConversationParticipant(models.Model):
    conversation = models.ForeignKey(
        Conversation, on_delete=models.CASCADE, related_name='participants', db_index=True
    )
    user = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='conversations', db_index=True)
    last_read_at = models.DateTimeField(null=True, blank=True)
    is_muted = models.BooleanField(default=False)
    joined_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('conversation', 'user')

    def __str__(self):
        return f"{self.user_id} in conversation #{self.conversation_id}"


class Message(models.Model):
    MESSAGE_TYPE_CHOICES = [
        ('text', 'Text'), ('image', 'Image'), ('file', 'File'), ('scan', 'Scan')
    ]

    conversation = models.ForeignKey(
        Conversation, on_delete=models.CASCADE, related_name='messages', db_index=True
    )
    sender = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='sent_messages', db_index=True)
    content = models.TextField(blank=True)
    message_type = models.CharField(max_length=10, choices=MESSAGE_TYPE_CHOICES, default='text')
    is_read = models.BooleanField(default=False, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['conversation', 'created_at']

    def __str__(self):
        return f"Message by {self.sender_id} in conv #{self.conversation_id}"


class MessageAttachment(models.Model):
    message = models.ForeignKey(Message, on_delete=models.CASCADE, related_name='attachments', db_index=True)
    file_url = models.URLField()
    file_name = models.CharField(max_length=255, blank=True)
    mime_type = models.CharField(max_length=100, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['id']

    def __str__(self):
        return f"{self.file_name} — message #{self.message_id}"


class Notification(models.Model):
    NOTIFICATION_TYPE_CHOICES = [
        ('scan_result', 'Scan Result'), ('appointment', 'Appointment'),
        ('prescription', 'Prescription'), ('delivery', 'Delivery'),
        ('order', 'Order'), ('system', 'System'), ('community', 'Community'),
    ]

    user = models.ForeignKey('auth_app.User', on_delete=models.CASCADE, related_name='notifications', db_index=True)
    title = models.CharField(max_length=255)
    body = models.TextField()
    notification_type = models.CharField(max_length=20, choices=NOTIFICATION_TYPE_CHOICES, db_index=True)
    target_type = models.CharField(max_length=50, blank=True, db_index=True)
    target_id = models.BigIntegerField(null=True, blank=True, db_index=True)
    is_read = models.BooleanField(default=False, db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        return f"{self.notification_type} for user {self.user_id}"


class AlertSubscription(models.Model):
    CHANNEL_CHOICES = [('push', 'Push'), ('email', 'Email'), ('sms', 'SMS')]

    user = models.ForeignKey(
        'auth_app.User', on_delete=models.CASCADE, related_name='alert_subscriptions', db_index=True
    )
    topic = models.CharField(max_length=100, db_index=True)
    channel = models.CharField(max_length=10, choices=CHANNEL_CHOICES, default='push')
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'topic', 'channel')

    def __str__(self):
        return f"{self.user_id} subscribed to {self.topic} via {self.channel}"
