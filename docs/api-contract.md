# API Contract Documentation

## Base URL
```
http://localhost:8000/api/v1
```

## Authentication
All authenticated endpoints require a Bearer token in the Authorization header:
```
Authorization: Bearer <access_token>
```

## Standard Response Format

### Success Response
```json
{
  "success": true,
  "message": "Success",
  "data": { ... }
}
```

### Error Response
```json
{
  "success": false,
  "message": "Error description",
  "details": { ... }
}
```

## Endpoints

### Auth Endpoints

#### POST /auth/register
Register a new user.

**Request:**
```json
{
  "full_name": "John Doe",
  "email": "john@example.com",
  "password": "SecurePass123",
  "timezone": "UTC"
}
```

**Response:** UserResponse (201 Created)

#### POST /auth/login
Authenticate user and get tokens.

**Request:**
```json
{
  "email": "john@example.com",
  "password": "SecurePass123"
}
```

**Response:**
```json
{
  "access_token": "eyJ0eXAiOiJKV1QiLCJ...",
  "refresh_token": "eyJ0eXAiOiJKV1QiLCJ...",
  "token_type": "bearer"
}
```

#### POST /auth/refresh
Refresh access token.

**Request:**
```json
{
  "refresh_token": "eyJ0eXAiOiJKV1QiLCJ..."
}
```

**Response:** TokenResponse

#### GET /auth/me
Get current user information.

**Response:**
```json
{
  "id": 1,
  "full_name": "John Doe",
  "email": "john@example.com",
  "timezone": "UTC",
  "is_active": true,
  "created_at": "2026-05-15T10:00:00"
}
```

### Medication Endpoints

#### GET /medications
Get all medications for current user.

**Query Parameters:**
- `include_reminders` (bool): Include reminder data
- `active_only` (bool): Only active medications

**Response:** List of MedicationResponse

#### POST /medications
Create a new medication.

**Request:**
```json
{
  "name": "Aspirin",
  "dosage": "100mg",
  "form": "tablet",
  "instructions": "Take with food",
  "start_date": "2026-05-15",
  "end_date": "2026-06-15",
  "frequency_type": "daily",
  "frequency_interval": 1
}
```

**Response:** MedicationResponse (201 Created)

#### GET /medications/{id}
Get medication by ID.

#### PUT /medications/{id}
Update medication.

#### DELETE /medications/{id}
Delete medication.

### Reminder Endpoints

#### GET /reminders
Get reminders for user.

**Query Parameters:**
- `medication_id` (int): Filter by medication

#### POST /reminders
Create a reminder.

**Request:**
```json
{
  "medication_id": 1,
  "reminder_time": "08:00",
  "days_of_week": [0, 1, 2, 3, 4],
  "enabled": true
}
```

#### PUT /reminders/{id}
Update reminder.

#### POST /reminders/{id}/mark-taken
Mark reminder as taken.

**Request:**
```json
{
  "scheduled_time": "2026-05-15T08:00:00",
  "notes": "Took with breakfast"
}
```

#### POST /reminders/{id}/skip
Mark reminder as skipped.

### Interaction Endpoints

#### POST /interactions/check
Check drug interactions.

**Request:**
```json
{
  "medication_names": ["Aspirin", "Warfarin", "Ibuprofen"]
}
```

**Response:**
```json
[
  {
    "id": 1,
    "medication_a": "Aspirin",
    "medication_b": "Warfarin",
    "severity": "high",
    "message": "May increase bleeding risk...",
    "source": "OpenFDA",
    "checked_at": "2026-05-15T10:00:00"
  }
]
```

#### GET /interactions/history
Get interaction check history.

**Query Parameters:**
- `limit` (int): Max results (default: 50)

### Calendar Endpoints

#### GET /calendar/logs
Get medication logs.

**Query Parameters:**
- `start_date` (date): Filter start
- `end_date` (date): Filter end
- `medication_id` (int): Filter by medication
- `limit` (int): Max results

#### GET /calendar/summary/{date}
Get daily summary for a specific date.

**Response:**
```json
{
  "date": "2026-05-15",
  "total_medications": 10,
  "taken": 8,
  "skipped": 1,
  "pending": 1
}
```

## Enums

### FrequencyType
- `daily`
- `weekly`
- `custom`
- `as_needed`

### SeverityLevel
- `low`
- `moderate`
- `high`
- `unknown`

### LogAction
- `taken`
- `skipped`
- `delayed`

## Error Codes

- **400** Bad Request: Invalid input
- **401** Unauthorized: Authentication required
- **403** Forbidden: Access denied
- **404** Not Found: Resource not found
- **409** Conflict: Resource conflict (e.g., duplicate email)
- **422** Unprocessable Entity: Validation error
- **500** Internal Server Error: Server error
