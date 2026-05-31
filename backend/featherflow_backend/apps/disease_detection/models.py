"""Disease detection app models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class DiseaseCategory(AuditedModel):
    """Category of poultry disease"""

    name = models.CharField(max_length=255)
    description = models.TextField(blank=True)

    class Meta:
        ordering = ['name']
        verbose_name_plural = 'Disease Categories'

    def __str__(self):
        return self.name


class Disease(AuditedModel):
    """Known poultry disease"""

    name = models.CharField(max_length=255)
    category = models.ForeignKey(
        DiseaseCategory,
        on_delete=models.PROTECT,
        related_name='diseases'
    )
    symptoms = models.TextField(blank=True)
    treatment = models.TextField(blank=True)
    prevention = models.TextField(blank=True)

    class Meta:
        ordering = ['name']

    def __str__(self):
        return self.name


class DiseaseScan(AuditedModel):
    """Disease detection scan submitted by a farmer"""

    STATUS_CHOICES = [
        ('pending', 'Pending'),
        ('processing', 'Processing'),
        ('completed', 'Completed'),
        ('failed', 'Failed'),
    ]

    farm = models.ForeignKey(
        'farm.Farm',
        on_delete=models.PROTECT,
        related_name='disease_scans'
    )
    batch = models.ForeignKey(
        'farm.Batch',
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='disease_scans'
    )
    scanned_by = models.ForeignKey(
        User,
        on_delete=models.PROTECT,
        related_name='disease_scans'
    )
    image_url = models.URLField(blank=True)
    status = models.CharField(max_length=20, choices=STATUS_CHOICES, default='pending')
    scan_date = models.DateField(auto_now_add=True)

    class Meta:
        ordering = ['-scan_date']
        indexes = [
            models.Index(fields=['farm']),
            models.Index(fields=['status']),
            models.Index(fields=['scan_date']),
        ]

    def __str__(self):
        return f"Scan {self.id} - {self.farm.name} ({self.status})"


class ScanResult(AuditedModel):
    """Result of a disease detection scan"""

    scan = models.OneToOneField(
        DiseaseScan,
        on_delete=models.CASCADE,
        related_name='result'
    )
    disease = models.ForeignKey(
        Disease,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='scan_results'
    )
    confidence_score = models.DecimalField(
        max_digits=5,
        decimal_places=2,
        null=True,
        blank=True,
        help_text='Confidence percentage 0-100'
    )
    recommendation = models.TextField(blank=True)
    is_confirmed = models.BooleanField(default=False)

    class Meta:
        ordering = ['-created_at']

    def __str__(self):
        disease_name = self.disease.name if self.disease else 'Unknown'
        return f"Result: {disease_name} for scan {self.scan_id}"


class MLModelRegistry(AuditedModel):
    STATUS_CHOICES = [('draft', 'Draft'), ('active', 'Active'), ('deprecated', 'Deprecated')]

    name = models.CharField(max_length=255)
    version = models.CharField(max_length=50)
    status = models.CharField(max_length=12, choices=STATUS_CHOICES, default='draft', db_index=True)
    accuracy_metrics = models.JSONField(default=dict)
    deployed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        unique_together = ('name', 'version')
        ordering = ['-deployed_at']

    def __str__(self):
        return f"{self.name} v{self.version} ({self.status})"


class ScanImage(models.Model):
    scan = models.ForeignKey(DiseaseScan, on_delete=models.CASCADE, related_name='images', db_index=True)
    image_url = models.URLField()
    image_quality_score = models.DecimalField(max_digits=5, decimal_places=2, null=True, blank=True)
    quality_passed = models.BooleanField(default=True)
    uploaded_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['scan', 'id']

    def __str__(self):
        return f"Image for scan #{self.scan_id} (passed={self.quality_passed})"


class MLTrainingFeedback(models.Model):
    scan = models.OneToOneField(DiseaseScan, on_delete=models.CASCADE, related_name='training_feedback', db_index=True)
    verified_by_doctor = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='ml_feedbacks', db_index=True
    )
    actual_disease = models.CharField(max_length=255, blank=True)
    is_ai_correct = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Feedback for scan #{self.scan_id} — correct={self.is_ai_correct}"


class FreeScanUsage(models.Model):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='free_scan_usage', db_index=True)
    scans_used = models.PositiveIntegerField(default=0)
    free_limit = models.PositiveIntegerField(default=3)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return f"{self.user.email} — {self.scans_used}/{self.free_limit} scans used"


class VaccinationReminder(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('done', 'Done'), ('overdue', 'Overdue')]

    farm = models.ForeignKey('farm.Farm', on_delete=models.CASCADE, related_name='vaccination_reminders', db_index=True)
    batch = models.ForeignKey(
        'farm.Batch', on_delete=models.CASCADE, related_name='vaccination_reminders', db_index=True
    )
    vaccine_name = models.CharField(max_length=255)
    due_date = models.DateField(db_index=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['due_date']

    def __str__(self):
        return f"{self.vaccine_name} due {self.due_date} ({self.status})"


class BiosecurityChecklist(models.Model):
    farm = models.ForeignKey(
        'farm.Farm', on_delete=models.CASCADE, related_name='biosecurity_checklists', db_index=True
    )
    checklist_date = models.DateField(db_index=True)
    items = models.JSONField(default=list)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-checklist_date']

    def __str__(self):
        return f"Biosecurity checklist {self.farm} on {self.checklist_date}"
