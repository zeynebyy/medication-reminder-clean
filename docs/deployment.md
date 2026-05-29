# Deployment Guide

## Production Deployment

### Backend Deployment

#### Prerequisites
- PostgreSQL 15+ database
- Python 3.11+
- Domain with SSL certificate
- (Optional) Redis for Celery

#### Environment Configuration

Create production `.env`:
```bash
# Database
DATABASE_URL=postgresql://user:secure_password@db-host:5432/medication_reminder

# Security
SECRET_KEY=generate-a-strong-random-secret-key-here
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30
REFRESH_TOKEN_EXPIRE_DAYS=7

# Application
APP_NAME=Medication Reminder API
APP_VERSION=1.0.0
DEBUG=False
API_V1_PREFIX=/api/v1

# CORS - Add your frontend domains
BACKEND_CORS_ORIGINS=["https://your-app.com","https://api.your-app.com"]

# OpenFDA
OPENFDA_API_BASE_URL=https://api.fda.gov/drug
OPENFDA_API_KEY=your-api-key-here
```

#### Docker Deployment

1. Build image:
```bash
docker build -t medication-backend:latest .
```

2. Run with docker-compose:
```bash
docker-compose -f docker-compose.prod.yml up -d
```

#### Manual Deployment

1. Install dependencies:
```bash
pip install -r requirements/base.txt
```

2. Run migrations:
```bash
alembic upgrade head
```

3. Start with Gunicorn:
```bash
gunicorn app.main:app -w 4 -k uvicorn.workers.UvicornWorker --bind 0.0.0.0:8000
```

#### Nginx Configuration

```nginx
server {
    listen 80;
    server_name api.your-domain.com;
    
    location / {
        proxy_pass http://localhost:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### Mobile Deployment

#### Android

1. Update `android/app/build.gradle`:
```gradle
android {
    defaultConfig {
        applicationId "com.yourcompany.medication_reminder"
        minSdkVersion 21
        targetSdkVersion 33
        versionCode 1
        versionName "1.0.0"
    }
    
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}
```

2. Generate keystore:
```bash
keytool -genkey -v -keystore medication-reminder-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias medication-reminder
```

3. Build APK/AAB:
```bash
flutter build apk --release
flutter build appbundle --release
```

4. Upload to Google Play Console

#### iOS

1. Update `ios/Runner/Info.plist`

2. Configure signing in Xcode

3. Build:
```bash
flutter build ios --release
```

4. Upload to App Store Connect

### Database Migration

#### Backup
```bash
pg_dump -h localhost -U user -d medication_reminder > backup.sql
```

#### Restore
```bash
psql -h localhost -U user -d medication_reminder < backup.sql
```

### Monitoring

#### Backend Logging
Configure structured logging:
```python
import logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler("app.log"),
        logging.StreamHandler()
    ]
)
```

#### Health Checks
- `/health` endpoint for load balancer
- Database connection check
- External API availability check

### Performance Optimization

1. **Database:**
   - Add indexes on frequently queried columns
   - Use connection pooling
   - Enable query caching

2. **API:**
   - Enable gzip compression
   - Implement rate limiting
   - Cache interaction check results

3. **Mobile:**
   - Optimize image assets
   - Enable code splitting
   - Minimize network requests

### Security Checklist

- [ ] Use HTTPS everywhere
- [ ] Rotate SECRET_KEY regularly
- [ ] Enable SQL query logging (temporarily for audit)
- [ ] Implement rate limiting
- [ ] Set up CORS properly
- [ ] Use strong passwords
- [ ] Enable database encryption
- [ ] Regular security audits
- [ ] Keep dependencies updated

### Scaling Considerations

#### Horizontal Scaling
- Use load balancer (Nginx/HAProxy)
- Stateless backend design allows multiple instances
- Shared PostgreSQL database
- Redis for shared cache

#### Background Jobs
Migrate from APScheduler to Celery:
```python
# Install
pip install celery redis

# celery_app.py
from celery import Celery
app = Celery('medication_reminder', broker='redis://localhost:6379/0')

# Start worker
celery -A celery_app worker --loglevel=info
```

### Backup Strategy

1. **Database:** Daily automated backups
2. **Application logs:** Centralized logging (ELK stack)
3. **User data:** GDPR-compliant storage
4. **Disaster recovery:** Multi-region replication

## Local Development

### Quick Start
```bash
# Backend
cd backend
docker-compose up -d
uvicorn app.main:app --reload

# Mobile
cd mobile
flutter pub get
flutter run
```

### Database Reset
```bash
# Drop all tables
alembic downgrade base

# Recreate
alembic upgrade head
```

### Testing
```bash
# Backend
pytest --cov=app tests/

# Mobile
flutter test
```
