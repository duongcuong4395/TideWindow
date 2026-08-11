# API Contracts — Auto-generated from PRD + Network Layer
# Updated after Phase 3 completes

## Base URL
# Production:  (from PRD)
# Staging:     (from PRD)
# Development: http://localhost:8080

## Authentication
# Type: Bearer JWT
# Header: Authorization: Bearer {token}
# Refresh endpoint: POST /auth/refresh

## Endpoints
<!-- Claude documents each endpoint discovered in PRD -->
<!--
### GET /users/me
Response: UserDTO { id, email, name, avatarURL }
Auth: Required
Errors: 401 (expired), 403 (forbidden)

### POST /auth/login
Body: { email: String, password: String }
Response: { accessToken, refreshToken, expiresIn }
Auth: None
-->
