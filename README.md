# İlaç Hatırlatıcı - Medication Reminder

> **Bitirme Projesi** - Profesyonel ilaç hatırlatma ve etkileşim kontrolü mobil uygulaması
    Zeyneb BAYRAM 22080410005
## 📋 Proje Hakkında

Bu proje, kullanıcıların ilaç alım zamanlarını takip etmelerini, hatırlatmalar almalarını ve ilaç etkileşimlerini kontrol etmelerini sağlayan kapsamlı bir mobil uygulama sistemidir.

### Özellikler

- ✅ Kullanıcı kimlik doğrulama (JWT tabanlı)
- 💊 İlaç yönetimi (CRUD işlemleri)
- ⏰ Hatırlatma sistemi (lokal bildirimler)
- ⚠️ İlaç etkileşim kontrolü (OpenFDA API)
- 📅 Takvim ve geçmiş takibi
- 📱 Offline-first mimari (SQLite cache)
- 🔄 Otomatik senkronizasyon
- 👤 Profil ve ayarlar

## 🏗️ Teknoloji Stack'i

### Backend
- **Framework:** FastAPI 0.109
- **Database:** PostgreSQL 15
- **ORM:** SQLAlchemy 2.0
- **Migration:** Alembic
- **Auth:** JWT (python-jose)
- **Scheduler:** APScheduler
- **API:** OpenFDA Drug Interaction API

### Frontend (Mobile)
- **Framework:** Flutter 3.x (Dart)
- **State Management:** Riverpod
- **HTTP Client:** Dio
- **Local DB:** SQLite
- **Notifications:** flutter_local_notifications
- **Storage:** flutter_secure_storage

## 📁 Proje Yapısı

```
medication-reminder/
├── backend/
│   ├── app/
│   │   ├── api/v1/endpoints/    # API endpoint'leri
│   │   ├── core/                # Çekirdek yapılar (config, security, db)
│   │   ├── models/              # SQLAlchemy modelleri
│   │   ├── schemas/             # Pydantic şemaları
│   │   ├── repositories/        # Veri erişim katmanı
│   │   ├── services/            # İş mantığı katmanı
│   │   └── utils/               # Yardımcı fonksiyonlar
│   ├── alembic/                 # Database migration'ları
│   ├── tests/                   # Backend testleri
│   └── requirements/            # Python bağımlılıkları
│
├── mobile/
│   ├── lib/
│   │   ├── app/                 # Uygulama yapılandırması
│   │   ├── core/                # Çekirdek altyapı (network, storage, theme)
│   │   ├── features/            # Özellik bazlı modüller
│   │   │   ├── auth/            # Kimlik doğrulama
│   │   │   ├── home/            # Ana sayfa
│   │   │   ├── medications/     # İlaç yönetimi
│   │   │   ├── interactions/    # Etkileşim kontrol
│   │   │   ├── calendar/        # Takvim ve geçmiş
│   │   │   └── profile/         # Profil ve ayarlar
│   │   └── shared/              # Ortak bileşenler
│   ├── assets/                  # Görseller ve iconlar
│   └── test/                    # Flutter testleri
│
└── docs/                        # Dokümantasyon
```

## 🚀 Kurulum ve Çalıştırma

### Backend Kurulumu

1. **Bağımlılıkları yükleyin:**
```bash
cd backend
pip install -r requirements/dev.txt
```

2. **Çevre değişkenlerini yapılandırın:**
```bash
cp .env.example .env
# .env dosyasını düzenleyin (DATABASE_URL, SECRET_KEY, vb.)
```

3. **Veritabanı migration'larını çalıştırın:**
```bash
alembic upgrade head
```

4. **Uygulamayı başlatın:**
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Docker ile:**
```bash
cd backend
docker-compose up -d
```

API dokümantasyonu: http://localhost:8000/docs

### Mobile Kurulumu

1. **Bağımlılıkları yükleyin:**
```bash
cd mobile
flutter pub get
```

2. **Code generation (DTO modelleri için):**
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

3. **API Base URL'ini yapılandırın:**
`lib/core/config/app_config.dart` dosyasındaki `apiBaseUrl` değerini güncelleyin.

4. **Uygulamayı çalıştırın:**
```bash
flutter run
```

## 🔐 Kimlik Doğrulama Akışı

1. Kullanıcı kayıt/giriş yapar
2. Backend JWT access ve refresh token döner
3. Token'lar güvenli storage'da saklanır
4. Her API isteğinde access token header'a eklenir
5. Token süresi dolduğunda otomatik refresh

## 📊 Veritabanı Şeması

### Temel Tablolar
- **users:** Kullanıcı bilgileri
- **medications:** İlaç kayıtları
- **reminders:** Hatırlatma zamanları
- **interaction_warnings:** Etkileşim uyarıları
- **medication_logs:** İlaç alma geçmişi

## 🔔 Hatırlatma Sistemi

### Backend
- APScheduler ile periyodik reminder kontrolü
- `next_trigger_at` alanı ile optimize edilmiş sorgular
- Gelecek entegrasyon için push notification altyapısı

### Mobile
- flutter_local_notifications ile lokal bildirimler
- İlaç değişikliklerinde otomatik yeniden planlama
- Arka planda çalışma desteği

## ⚠️ İlaç Etkileşim Kontrolü

- **Provider Pattern:** Esnek API sağlayıcı mimarisi
- **OpenFDA:** Birincil veri kaynağı
- **Cache:** 24 saat geçerli etkileşim sonuçları
- **Severity Seviyeleri:** Low, Moderate, High, Unknown

## 🧪 Test

### Backend Testleri
```bash
cd backend
pytest
pytest --cov=app tests/
```

### Mobile Testleri
```bash
cd mobile
flutter test
```

## 📚 API Endpoint'leri

### Auth
- `POST /api/v1/auth/register` - Kayıt
- `POST /api/v1/auth/login` - Giriş
- `POST /api/v1/auth/refresh` - Token yenileme
- `GET /api/v1/auth/me` - Kullanıcı bilgisi

### Medications
- `GET /api/v1/medications` - İlaç listesi
- `POST /api/v1/medications` - Yeni ilaç
- `GET /api/v1/medications/{id}` - İlaç detayı
- `PUT /api/v1/medications/{id}` - İlaç güncelleme
- `DELETE /api/v1/medications/{id}` - İlaç silme

### Reminders
- `GET /api/v1/reminders` - Hatırlatma listesi
- `POST /api/v1/reminders` - Yeni hatırlatma
- `PUT /api/v1/reminders/{id}` - Hatırlatma güncelleme
- `POST /api/v1/reminders/{id}/mark-taken` - Alındı işaretle
- `POST /api/v1/reminders/{id}/skip` - Atlandı işaretle

### Interactions
- `POST /api/v1/interactions/check` - Etkileşim kontrolü
- `GET /api/v1/interactions/history` - Etkileşim geçmişi

### Calendar
- `GET /api/v1/calendar/logs` - İlaç logları
- `GET /api/v1/calendar/summary/{date}` - Günlük özet

## 🎨 Tasarım Prensipleri

- **Clean Architecture:** Domain, Data, Presentation katmanları
- **MVVM Pattern:** Flutter UI ayrımı
- **Repository Pattern:** Veri erişim abstraction
- **Provider Pattern:** Servis entegrasyonu
- **Offline-First:** SQLite cache ile çalışma

## 🔒 Güvenlik

- Bcrypt ile password hashing
- JWT token tabanlı auth
- HTTPS enforced (production)
- SQL injection koruması (SQLAlchemy)
- XSS koruması
- CORS yapılandırması
- Input validation (Pydantic)

## 🚧 Geliştirme Notları

### Devam Eden Geliştirmeler
- [ ] Push notification entegrasyonu
- [ ] DrugBank API alternatif provider
- [ ] Çoklu dil desteği (i18n)
- [ ] Dark mode iyileştirmeleri
- [ ] Biometric authentication
- [ ] Export/import ilaç listesi
- [ ] Doktor ve eczane entegrasyonu

### Bilinen Sorunlar
- OpenFDA API'nin interaction verileri sınırlı
- Offline senkronizasyon conflict resolution basit

## 📝 Lisans

Bu proje eğitim amaçlı bir bitirme projesidir.

## 👨‍💻 Geliştirici

Verdent AI tarafından oluşturulmuştur.

## 📞 İletişim

Sorularınız için proje deposu issue'larını kullanabilirsiniz.

---

**NOT:** Production kullanımı için:
1. `.env` dosyasındaki SECRET_KEY'i değiştirin
2. PostgreSQL production ayarlarını yapın
3. HTTPS sertifikası ekleyin
4. OpenFDA API key alın (rate limit için)
5. Sentry/monitoring ekleyin
6. Backup stratejisi oluşturun
