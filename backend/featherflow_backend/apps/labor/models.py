"""Labor management models"""

from django.db import models
from django.contrib.auth import get_user_model
from featherflow_backend.apps.core.models import AuditedModel

User = get_user_model()


class FarmWorker(AuditedModel):
    ROLE_CHOICES = [
        ('shed_supervisor', 'Shed Supervisor'),
        ('feed_operator', 'Feed Operator'),
        ('egg_collector', 'Egg Collector'),
        ('cleaner', 'Cleaner'),
        ('medicine_handler', 'Medicine Handler'),
    ]
    STATUS_CHOICES = [('active', 'Active'), ('inactive', 'Inactive')]

    farm = models.ForeignKey('farm.Farm', on_delete=models.PROTECT, related_name='workers')
    user = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True, related_name='farm_worker_profiles'
    )
    name = models.CharField(max_length=255)
    role = models.CharField(max_length=30, choices=ROLE_CHOICES)
    phone = models.CharField(max_length=20, blank=True)
    hire_date = models.DateField()
    daily_wage = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    monthly_salary = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='active')

    class Meta:
        ordering = ['farm', 'name']
        indexes = [models.Index(fields=['farm']), models.Index(fields=['status'])]

    def __str__(self):
        return f"{self.name} ({self.get_role_display()}) — {self.farm.name}"


class WorkerAttendance(AuditedModel):
    STATUS_CHOICES = [('Present', 'Present'), ('Late', 'Late'), ('Absent', 'Absent')]

    worker = models.ForeignKey(FarmWorker, on_delete=models.CASCADE, related_name='attendance_records')
    date = models.DateField(db_index=True)
    check_in_time = models.TimeField(null=True, blank=True)
    check_out_time = models.TimeField(null=True, blank=True)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='Present')

    class Meta:
        unique_together = ('worker', 'date')
        ordering = ['-date']

    def __str__(self):
        return f"{self.worker.name} — {self.date} ({self.status})"


class Payroll(AuditedModel):
    STATUS_CHOICES = [('Pending', 'Pending'), ('Paid', 'Paid')]

    worker = models.ForeignKey(FarmWorker, on_delete=models.CASCADE, related_name='payrolls')
    month = models.DateField(help_text='First day of the payroll month')
    days_worked = models.PositiveIntegerField(default=0)
    total_amount = models.DecimalField(max_digits=12, decimal_places=2)
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='Pending')

    class Meta:
        unique_together = ('worker', 'month')
        ordering = ['-month']

    def __str__(self):
        return f"{self.worker.name} payroll {self.month.strftime('%b %Y')}"


class WorkerTask(AuditedModel):
    STATUS_CHOICES = [('pending', 'Pending'), ('in_progress', 'In Progress'), ('done', 'Done')]

    worker = models.ForeignKey(FarmWorker, on_delete=models.CASCADE, related_name='tasks', db_index=True)
    farm = models.ForeignKey('farm.Farm', on_delete=models.CASCADE, related_name='worker_tasks', db_index=True)
    task_description = models.TextField()
    assigned_date = models.DateField(db_index=True)
    status = models.CharField(max_length=15, choices=STATUS_CHOICES, default='pending', db_index=True)

    class Meta:
        ordering = ['-assigned_date']

    def __str__(self):
        return f"{self.worker.name} — {self.task_description[:60]} ({self.status})"
