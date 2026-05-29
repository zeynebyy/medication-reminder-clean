# Architecture Documentation

## System Overview

The Medication Reminder application follows a clean architecture pattern with clear separation between backend and frontend layers.

### Backend Architecture

```
┌─────────────────────────────────────────────┐
│              FastAPI Application             │
├─────────────────────────────────────────────┤
│  API Layer (Endpoints)                      │
│    ├── Auth                                 │
│    ├── Medications                          │
│    ├── Reminders                            │
│    ├── Interactions                         │
│    └── Calendar                             │
├─────────────────────────────────────────────┤
│  Service Layer (Business Logic)             │
│    ├── AuthService                          │
│    ├── ReminderService                      │
│    ├── InteractionService                   │
│    └── InteractionProvider (OpenFDA)        │
├─────────────────────────────────────────────┤
│  Repository Layer (Data Access)             │
│    ├── UserRepository                       │
│    ├── MedicationRepository                 │
│    ├── ReminderRepository                   │
│    ├── InteractionRepository                │
│    └── MedicationLogRepository              │
├─────────────────────────────────────────────┤
│  Database Layer (SQLAlchemy + PostgreSQL)   │
└─────────────────────────────────────────────┘
```

### Mobile Architecture (Flutter)

```
┌─────────────────────────────────────────────┐
│         Presentation Layer (UI)             │
│    ├── Screens                              │
│    ├── Widgets                              │
│    └── Providers (Riverpod)                 │
├─────────────────────────────────────────────┤
│         Domain Layer (Business Logic)       │
│    ├── Entities                             │
│    ├── Repositories (Interfaces)            │
│    └── Use Cases                            │
├─────────────────────────────────────────────┤
│         Data Layer                          │
│    ├── Models (DTOs)                        │
│    ├── DataSources (Remote + Local)        │
│    └── Repository Implementations           │
├─────────────────────────────────────────────┤
│         Core Infrastructure                 │
│    ├── API Client (Dio)                     │
│    ├── Local DB (SQLite)                    │
│    ├── Secure Storage                       │
│    └── Notifications                        │
└─────────────────────────────────────────────┘
```

## Data Flow

### Authentication Flow
1. User submits credentials via UI
2. Repository calls remote datasource
3. API client sends request to backend
4. Backend validates and returns JWT tokens
5. Tokens stored in secure storage
6. User entity cached locally

### Medication Management Flow
1. User creates/updates medication
2. Local SQLite updated immediately (offline-first)
3. Sync queue records operation
4. Background sync sends to backend
5. Backend processes and stores in PostgreSQL
6. Local cache updated with server response

### Reminder Notification Flow
1. User sets reminder time
2. Local notification scheduled via flutter_local_notifications
3. Backend scheduler also tracks for multi-device sync
4. Notification triggers at scheduled time
5. User action (taken/skipped) recorded locally
6. Log synced to backend

### Drug Interaction Check Flow
1. User requests interaction check
2. Backend queries OpenFDA API
3. Results parsed and stored in database
4. Warning returned to mobile app
5. Results cached locally for 24 hours
6. Severity-based UI rendering on mobile

## Key Design Decisions

1. **Offline-First Mobile:** SQLite cache ensures app works without connectivity
2. **Repository Pattern:** Abstracts data sources for testability
3. **Provider Architecture:** Drug interaction sources can be swapped/extended
4. **JWT Auth:** Stateless authentication with refresh token rotation
5. **Scheduler Service:** APScheduler for reminder processing (scalable to Celery)
6. **Clean Architecture:** Separation of concerns for maintainability

## Security Considerations

- Password hashing with bcrypt
- JWT with short-lived access tokens
- Secure storage for tokens on mobile
- SQL injection prevention via ORM
- Input validation at multiple layers
- CORS configuration for web clients

## Scalability Notes

- Database indexes on frequently queried columns
- Connection pooling for PostgreSQL
- Pagination support in API endpoints
- Background job processing ready for queue systems
- Horizontal scaling possible with stateless backend
