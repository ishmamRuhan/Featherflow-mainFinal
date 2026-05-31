"""Authentication app models"""

import uuid
from django.db import models
from django.contrib.auth.models import AbstractBaseUser, BaseUserManager, PermissionsMixin
from django.utils import timezone
from featherflow_backend.apps.core.models import TimestampedModel


class UserManager(BaseUserManager):
    """Custom user manager"""
    
    def create_user(self, email, password=None, **extra_fields):
        """Create and save a regular user"""
        if not email:
            raise ValueError('Email must be set')
        
        email = self.normalize_email(email)
        user = self.model(email=email, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user
    
    def create_superuser(self, email, password=None, **extra_fields):
        """Create and save a superuser"""
        extra_fields.setdefault('is_staff', True)
        extra_fields.setdefault('is_superuser', True)
        extra_fields.setdefault('is_active', True)
        
        if not extra_fields.get('is_staff'):
            raise ValueError('Superuser must have is_staff=True')
        if not extra_fields.get('is_superuser'):
            raise ValueError('Superuser must have is_superuser=True')
        
        return self.create_user(email, password, **extra_fields)


class User(AbstractBaseUser, PermissionsMixin, TimestampedModel):
    """Custom User model with Firebase integration"""
    
    ROLE_CHOICES = [
        ('farmer', 'Farmer'),
        ('doctor', 'Doctor (Veterinarian)'),
        ('delivery', 'Delivery Person'),
        ('pharmacy', 'Pharmacy Manager'),
        ('researcher', 'Researcher'),
        ('admin', 'Administrator'),
        ('laborer', 'Farm Laborer'),
    ]
    
    id = models.UUIDField(primary_key=True, default=uuid.uuid4, editable=False)
    
    # Basic info
    email = models.EmailField(unique=True, db_index=True)
    phone_number = models.CharField(max_length=20, null=True, blank=True)
    first_name = models.CharField(max_length=150, blank=True)
    last_name = models.CharField(max_length=150, blank=True)
    
    # Firebase integration
    firebase_uid = models.CharField(
        max_length=255, 
        unique=True, 
        null=True, 
        blank=True,
        db_index=True,
        help_text='Firebase UID for authentication'
    )
    
    # Status
    is_active = models.BooleanField(default=True)
    is_staff = models.BooleanField(default=False)
    is_email_verified = models.BooleanField(default=False)
    is_phone_verified = models.BooleanField(default=False)
    
    # Profile
    profile_picture_url = models.URLField(null=True, blank=True)
    bio = models.TextField(blank=True)
    role = models.CharField(
        max_length=20, 
        choices=ROLE_CHOICES, 
        default='farmer',
        help_text='Primary role assigned at registration'
    )
    
    # Metadata
    last_login_at = models.DateTimeField(null=True, blank=True)
    last_login_ip = models.GenericIPAddressField(null=True, blank=True)
    login_count = models.PositiveIntegerField(default=0)
    is_suspended = models.BooleanField(default=False)
    suspension_reason = models.TextField(blank=True)
    suspended_until = models.DateTimeField(null=True, blank=True)
    
    # Language preference
    preferred_language = models.CharField(
        max_length=10,
        default='en',
        choices=[('en', 'English'), ('bn', 'Bengali')],
    )
    fcm_token = models.CharField(max_length=255, blank=True)

    objects = UserManager()
    
    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['first_name', 'last_name']
    
    class Meta:
        verbose_name = 'User'
        verbose_name_plural = 'Users'
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['email']),
            models.Index(fields=['firebase_uid']),
            models.Index(fields=['is_active']),
            models.Index(fields=['role']),
        ]
    
    def __str__(self):
        return f"{self.first_name} {self.last_name} ({self.email})"
    
    def get_full_name(self):
        return f"{self.first_name} {self.last_name}".strip()
    
    def update_last_login(self, ip_address=None):
        """Update last login timestamp and IP"""
        self.last_login_at = timezone.now()
        self.login_count += 1
        if ip_address:
            self.last_login_ip = ip_address
        self.save(update_fields=['last_login_at', 'login_count', 'last_login_ip'])
    
    def suspend(self, reason='', until=None):
        """Suspend user account"""
        self.is_suspended = True
        self.suspension_reason = reason
        self.suspended_until = until
        self.save()
    
    def unsuspend(self):
        """Reactivate suspended user"""
        self.is_suspended = False
        self.suspension_reason = ''
        self.suspended_until = None
        self.save()
    
    def is_suspension_active(self):
        """Check if suspension is currently active"""
        if not self.is_suspended:
            return False
        if self.suspended_until and timezone.now() > self.suspended_until:
            self.unsuspend()
            return False
        return True


class RolePermission(models.Model):
    """Define permissions for each role"""
    
    PERMISSION_CHOICES = [
        ('view_dashboard', 'View Dashboard'),
        ('create_farm', 'Create Farm'),
        ('edit_farm', 'Edit Farm'),
        ('delete_farm', 'Delete Farm'),
        ('view_farm', 'View Farm'),
        ('create_batch', 'Create Batch'),
        ('edit_batch', 'Edit Batch'),
        ('delete_batch', 'Delete Batch'),
        ('view_batch', 'View Batch'),
        ('create_feed', 'Create Feed'),
        ('edit_feed', 'Edit Feed'),
        ('view_feed', 'View Feed'),
        ('create_prescription', 'Create Prescription'),
        ('edit_prescription', 'Edit Prescription'),
        ('view_consultation', 'View Consultation'),
        ('create_consultation', 'Create Consultation'),
        ('manage_users', 'Manage Users'),
        ('view_reports', 'View Reports'),
        ('export_data', 'Export Data'),
        ('manage_subscriptions', 'Manage Subscriptions'),
    ]
    
    id = models.BigAutoField(primary_key=True)
    role = models.CharField(max_length=20, choices=User.ROLE_CHOICES)
    permission = models.CharField(max_length=100, choices=PERMISSION_CHOICES)
    created_at = models.DateTimeField(auto_now_add=True)
    
    class Meta:
        unique_together = ('role', 'permission')
        verbose_name = 'Role Permission'
        verbose_name_plural = 'Role Permissions'
    
    def __str__(self):
        return f"{self.role} - {self.permission}"


class FirebaseTokenCache(models.Model):
    """Cache Firebase tokens for performance"""
    
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='firebase_token_cache')
    firebase_uid = models.CharField(max_length=255, unique=True)
    token_hash = models.CharField(max_length=255)  # Hash of the token for comparison
    last_verified_at = models.DateTimeField(auto_now=True)
    
    class Meta:
        verbose_name = 'Firebase Token Cache'
        verbose_name_plural = 'Firebase Token Caches'
    
    def __str__(self):
        return f"Token cache for {self.user.email}"


class UserRole(models.Model):
    STATUS_CHOICES = [('pending', 'Pending'), ('approved', 'Approved'), ('rejected', 'Rejected')]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='user_roles', db_index=True)
    role = models.CharField(max_length=20, choices=User.ROLE_CHOICES, db_index=True)
    is_primary = models.BooleanField(default=False)
    approved_by = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='approved_roles', db_index=True
    )
    status = models.CharField(max_length=10, choices=STATUS_CHOICES, default='pending', db_index=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = ('user', 'role')
        verbose_name = 'User Role'

    def __str__(self):
        return f"{self.user.email} — {self.role}"


class UserDocument(models.Model):
    VERIFICATION_STATUS_CHOICES = [
        ('pending', 'Pending'), ('verified', 'Verified'), ('rejected', 'Rejected')
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='documents', db_index=True)
    document_type = models.CharField(max_length=100)
    document_category = models.CharField(max_length=100, blank=True)
    file_url = models.URLField()
    verification_status = models.CharField(
        max_length=10, choices=VERIFICATION_STATUS_CHOICES, default='pending', db_index=True
    )
    verified_by = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='verified_documents', db_index=True
    )
    expires_at = models.DateField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name = 'User Document'

    def __str__(self):
        return f"{self.user.email} — {self.document_type}"


class UserPaymentMethod(models.Model):
    METHOD_TYPE_CHOICES = [
        ('bkash', 'bKash'), ('nagad', 'Nagad'), ('bank', 'Bank'), ('rocket', 'Rocket')
    ]

    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name='payment_methods', db_index=True)
    method_type = models.CharField(max_length=20, choices=METHOD_TYPE_CHOICES, db_index=True)
    account_name = models.CharField(max_length=255, blank=True)
    account_number = models.CharField(max_length=100)
    bank_name = models.CharField(max_length=255, blank=True)
    is_primary = models.BooleanField(default=False)
    is_verified = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name = 'User Payment Method'

    def __str__(self):
        return f"{self.user.email} — {self.method_type} ({self.account_number})"


class AppPermission(models.Model):
    """Platform-level permission catalogue (separate from Django auth.Permission)."""

    codename = models.CharField(max_length=100, unique=True)
    name = models.CharField(max_length=255)
    module = models.CharField(max_length=100, blank=True, db_index=True)

    class Meta:
        db_table = 'auth_app_apppermission'
        verbose_name = 'App Permission'

    def __str__(self):
        return f"{self.module}.{self.codename}"


class FarmerProfile(models.Model):
    EXPERIENCE_CHOICES = [
        ('beginner', 'Beginner'), ('intermediate', 'Intermediate'), ('expert', 'Expert')
    ]
    FEED_SOURCING_CHOICES = [
        ('self', 'Self-produced'), ('local', 'Local market'), ('company', 'Company-supplied')
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='farmer_profile', db_index=True)
    farm_name = models.CharField(max_length=255, blank=True)
    farm_type = models.CharField(max_length=50, blank=True)
    bird_count = models.PositiveIntegerField(default=0)
    registration_number = models.CharField(max_length=100, blank=True)
    years_in_farming = models.PositiveIntegerField(default=0)
    experience_level = models.CharField(max_length=15, choices=EXPERIENCE_CHOICES, blank=True)
    active_worker_count = models.PositiveIntegerField(default=0)
    primary_disease_issues = models.TextField(blank=True)
    feed_sourcing_method = models.CharField(max_length=10, choices=FEED_SOURCING_CHOICES, blank=True)
    current_vet_consultant = models.CharField(max_length=255, blank=True)
    farm_photos_urls = models.JSONField(default=list)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name = 'Farmer Profile'

    def __str__(self):
        return f"{self.user.email} — farmer"


class AdminProfile(models.Model):
    ADMIN_ROLE_CHOICES = [
        ('super_admin', 'Super Admin'), ('content_admin', 'Content Admin'),
        ('support_admin', 'Support Admin'), ('finance_admin', 'Finance Admin'),
    ]
    EMPLOYMENT_TYPE_CHOICES = [
        ('full_time', 'Full-time'), ('part_time', 'Part-time'), ('contract', 'Contract')
    ]

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='admin_profile', db_index=True)
    account_id = models.CharField(max_length=100, blank=True)
    job_title = models.CharField(max_length=255, blank=True)
    department = models.CharField(max_length=255, blank=True)
    admin_role = models.CharField(max_length=20, choices=ADMIN_ROLE_CHOICES, db_index=True)
    reporting_manager = models.ForeignKey(
        User, on_delete=models.SET_NULL, null=True, blank=True,
        related_name='direct_reports', db_index=True
    )
    employment_type = models.CharField(max_length=15, choices=EMPLOYMENT_TYPE_CHOICES, blank=True)
    access_level = models.PositiveSmallIntegerField(default=1)
    work_location = models.CharField(max_length=255, blank=True)
    prior_experience = models.TextField(blank=True)
    tech_skill_level = models.CharField(max_length=50, blank=True)
    confidentiality_agreement_signed = models.BooleanField(default=False)
    cv_url = models.URLField(blank=True)
    background_check_consent = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name = 'Admin Profile'

    def __str__(self):
        return f"{self.user.email} — {self.admin_role}"


class PharmacistProfile(models.Model):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name='pharmacist_profile', db_index=True)
    pharmacy = models.ForeignKey(
        'pharmacy.PharmacyProfile', on_delete=models.CASCADE,
        related_name='pharmacists', db_index=True
    )
    license_number = models.CharField(max_length=100, blank=True)
    council_registration = models.CharField(max_length=100, blank=True)
    is_responsible_pharmacist = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        verbose_name = 'Pharmacist Profile'

    def __str__(self):
        return f"{self.user.email} — pharmacist"
