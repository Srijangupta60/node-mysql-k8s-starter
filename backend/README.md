# Backend Application

## 1. Overview

The backend is developed using Node.js and Express.js. It provides REST API endpoints responsible for handling user-related operations and communicating with the MySQL database.

The backend acts as the application logic layer between the frontend and the database.

It receives HTTP requests from the frontend, validates the incoming data, executes SQL queries against MySQL, and returns JSON responses.

**Technologies Used**

| Technology | Purpose |
|---|---|
| Node.js 22 | JavaScript runtime environment |
| Express.js | HTTP server and REST API framework |
| MySQL2 | MySQL database connectivity |
| MySQL Connection Pool | Manages and reuses database connections |
| Docker | Packages the backend into a container |
| Kubernetes | Deploys and manages backend replicas |

## 2. Backend Directory Structure

All backend-related source files are maintained inside the `backend/` directory.

```text
backend/
├── Dockerfile
├── package.json
└── server.js
```

### File Responsibilities

| File | Description |
|---|---|
| `server.js` | Implements the Express server, API routes, validation, database queries, and health endpoint |
| `package.json` | Defines project metadata, dependencies, and application startup script |
| `Dockerfile` | Builds the backend Docker image using Node.js Alpine |

## 3. Backend Architecture

The backend receives requests from the frontend through the Nginx reverse proxy.

Its responsibilities include:

- Accepting HTTP requests.
- Processing JSON request bodies.
- Validating user input.
- Establishing database connectivity.
- Executing SQL queries.
- Handling database errors.
- Returning JSON responses.
- Providing an application health endpoint.

### Request Processing Flow

```text
Frontend
   |
   | HTTP Request
   v
Nginx Reverse Proxy
   |
   | Forward Request
   v
Express.js Server
   |
   | Validate Request
   v
API Route Handler
   |
   | Execute SQL Query
   v
MySQL Connection Pool
   |
   v
MySQL Database
   |
   | Query Result
   v
Express.js Server
   |
   | JSON Response
   v
Frontend
```

## 4. Express.js Server Configuration

**File:** `backend/server.js`

The backend initializes an Express application and listens on port `5000` by default.

```javascript
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');

const app = express();
const PORT = Number(process.env.PORT || 5000);

app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: false }));
app.use(cors({ origin: process.env.CORS_ORIGIN || '*' }));
```

### Middleware Configuration

| Middleware | Responsibility |
|---|---|
| `express.json()` | Parses incoming JSON request bodies |
| `express.urlencoded()` | Parses URL-encoded request bodies |
| `cors()` | Configures Cross-Origin Resource Sharing |

The application supports JSON request bodies with a maximum configured size of 1 MB.

The CORS origin is configurable through the `CORS_ORIGIN` environment variable. Its default value in the application is `*`.

## 5. Database Connectivity

The backend connects to MySQL using the `mysql2/promise` package.

It uses a MySQL connection pool instead of opening a new database connection for every API request.

```javascript
const pool = mysql.createPool({
  host: process.env.DB_HOST || 'mysql',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'cruduser',
  password: process.env.DB_PASSWORD || 'crudpassword',
  database: process.env.DB_NAME || 'cruddb',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});
```

### Database Connection Parameters

| Environment Variable | Purpose |
|---|---|
| `DB_HOST` | MySQL hostname or Kubernetes Service name |
| `DB_PORT` | MySQL database port |
| `DB_USER` | Database username |
| `DB_PASSWORD` | Database password |
| `DB_NAME` | Database name |
| `PORT` | Backend application port |

Default application values:

| Parameter | Default |
|---|---|
| Database Host | `mysql` |
| Database Port | `3306` |
| Database Name | `cruddb` |
| Application Port | `5000` |
| Connection Limit | `10` |

### Why Connection Pooling?

A connection pool maintains reusable database connections.

Instead of creating a new connection for every incoming request, the backend can reuse available connections.

The configured pool:

- Waits when all available connections are occupied.
- Supports up to 10 concurrent database connections.
- Uses an unlimited waiting queue (`queueLimit: 0`).

## 6. Input Validation

Before inserting or updating user records, the backend validates all four required fields.

The application uses the following fields:

| Field | Data Type | Maximum Length |
|---|---|---:|
| Name | String | 100 |
| Fathername | String | 100 |
| Address | String | 255 |
| Pincode | String | 20 |

Validation includes:

- Checking that each field is provided.
- Ensuring that each value is a non-empty string.
- Removing leading and trailing whitespace.
- Checking the maximum permitted field length.

If validation fails, the backend returns an HTTP `400 Bad Request` response with an appropriate error message.

## 7. REST API Endpoints

The backend exposes REST API endpoints to perform Create, Read, Update, and Delete operations.

### 7.1 Health Check

**Endpoint:**

```http
GET /health
```

The health endpoint checks whether the backend can communicate with the MySQL database.

It executes:

```sql
SELECT 1;
```

Possible responses:

Successful database connectivity:

```json
{
  "status": "ok",
  "database": "connected"
}
```

Database unavailable:

```json
{
  "status": "error",
  "database": "unavailable"
}
```

HTTP status codes:

- `200 OK` — Application and database are reachable.
- `503 Service Unavailable` — Database connectivity check failed.

This endpoint is used by Docker and Kubernetes health checks.

### 7.2 Get All Users

**Endpoint:**

```http
GET /app/home
```

**Endpoint:**

```http
GET /app/getUser
```

Both endpoints use the same backend handler and return the user records from MySQL.

SQL query:

```sql
SELECT
    id,
    name,
    fathername,
    address,
    pincode,
    created_at,
    updated_at
FROM users
ORDER BY id DESC;
```

Successful response:

```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "name": "Asha",
      "fathername": "Ravi",
      "address": "Delhi",
      "pincode": "110001"
    }
  ]
}
```

The API returns the records ordered by descending user ID.

### 7.3 Add User

**Endpoint:**

```http
POST /app/addUser
```

This API creates a new user record in the MySQL database.

Request body:

```json
{
  "name": "Asha",
  "fathername": "Ravi",
  "address": "Delhi",
  "pincode": "110001"
}
```

SQL query:

```sql
INSERT INTO users
(name, fathername, address, pincode)
VALUES (?, ?, ?, ?);
```

The backend uses parameterized SQL queries to pass user-supplied values separately from the SQL statement.

Successful response:

```json
{
  "success": true,
  "message": "User added successfully.",
  "id": 1
}
```

HTTP status codes:

- `201 Created` — User created successfully.
- `400 Bad Request` — Input validation failed.
- `500 Internal Server Error` — Database operation failed.

### 7.4 Update User

**Endpoint:**

```http
PUT /app/updateUser/:id
```

This API updates an existing user record using its unique ID.

Example:

```http
PUT /app/updateUser/1
```

Request body:

```json
{
  "name": "Asha Sharma",
  "fathername": "Ravi Sharma",
  "address": "Noida",
  "pincode": "201301"
}
```

SQL query:

```sql
UPDATE users
SET
    name = ?,
    fathername = ?,
    address = ?,
    pincode = ?
WHERE id = ?;
```

The backend validates the user ID and all four input fields before executing the update.

Successful response:

```json
{
  "success": true,
  "message": "User updated successfully."
}
```

HTTP status codes:

- `200 OK` — User updated successfully.
- `400 Bad Request` — Invalid user ID or input.
- `404 Not Found` — User does not exist.
- `500 Internal Server Error` — Database operation failed.

### 7.5 Delete User

**Endpoint:**

```http
DELETE /app/deleteUser/:id
```

This API deletes a user record using its unique ID.

Example:

```http
DELETE /app/deleteUser/1
```

SQL query:

```sql
DELETE FROM users
WHERE id = ?;
```

Successful response:

```json
{
  "success": true,
  "message": "User deleted successfully."
}
```

HTTP status codes:

- `200 OK` — User deleted successfully.
- `400 Bad Request` — Invalid user ID.
- `404 Not Found` — User does not exist.
- `500 Internal Server Error` — Database operation failed.

## 8. Error Handling

The backend handles errors during database operations and API requests.

Examples include:

- Database connection failures.
- Invalid user input.
- Invalid user IDs.
- Requests for records that do not exist.
- Unexpected server errors.
- Requests to undefined API routes.

Detailed errors are written to the backend logs, while API responses return generic error messages where appropriate.

The application also provides a fallback handler for undefined routes.

For example:

```json
{
  "success": false,
  "message": "Route not found: GET /invalid"
}
```

## 9. Docker Implementation

The backend is packaged into a Docker image using the official Node.js 22 Alpine image.

**File:** `backend/Dockerfile`

```dockerfile
FROM node:22-alpine

WORKDIR /app

COPY package*.json ./
RUN npm install --omit=dev

COPY server.js ./server.js

ENV NODE_ENV=production
EXPOSE 5000

USER node
CMD ["npm", "start"]
```

### Dockerfile Explanation

| Instruction | Responsibility |
|---|---|
| `FROM node:22-alpine` | Uses the Node.js 22 Alpine base image |
| `WORKDIR /app` | Sets the application working directory |
| `COPY package*.json ./` | Copies package metadata |
| `RUN npm install --omit=dev` | Installs production dependencies |
| `COPY server.js ./server.js` | Copies the backend source code |
| `ENV NODE_ENV=production` | Sets the Node.js environment |
| `EXPOSE 5000` | Documents the application listening port |
| `USER node` | Runs the application as a non-root user |
| `CMD ["npm", "start"]` | Starts the Express application |

### Build the Backend Image

Run from the project root:

```bash
docker build -t crud-backend:latest ./backend
```

### Run the Backend Container Independently

```bash
docker run -d \
  --name crud-backend \
  -p 5000:5000 \
  -e DB_HOST=<MYSQL_HOST> \
  -e DB_USER=<MYSQL_USER> \
  -e DB_PASSWORD=<MYSQL_PASSWORD> \
  -e DB_NAME=cruddb \
  crud-backend:latest
```

The MySQL hostname and credentials must refer to an accessible database.

For normal application execution, Docker Compose starts the backend and MySQL together.

## 10. Docker Compose Deployment

The backend is deployed with MySQL using Docker Compose.

The backend connects to the MySQL service through the internal Docker network using:

```text
DB_HOST=mysql
DB_PORT=3306
```

The Compose configuration also includes a backend health check that periodically requests:

```http
GET /health
```

The frontend service depends on the backend becoming healthy, and the backend depends on MySQL becoming healthy.

This establishes the intended startup sequence:

```text
MySQL
  |
  | Healthy
  v
Backend
  |
  | Healthy
  v
Frontend
```

Run the application from the project root:

```bash
docker compose up --build -d
```

Check container status:

```bash
docker compose ps
```

View backend logs:

```bash
docker compose logs -f backend
```

## 11. Kubernetes Deployment

The backend is deployed to Azure Kubernetes Service using a Kubernetes Deployment and ClusterIP Service.

**Directory:**

```text
kubernetes/
└── base/
    └── backend/
        ├── deployment.yml
        └── service.yml
```

### 11.1 Backend Deployment

**Manifest:** `kubernetes/base/backend/deployment.yml`

The Deployment manages two backend replicas.

Configuration:

| Property | Value |
|---|---|
| Deployment name | `backend` |
| Replicas | 2 |
| Container port | 5000 |
| Image | Backend image from Azure Container Registry |
| Image pull policy | Always |
| CPU request | 100m |
| CPU limit | 500m |
| Memory request | 128Mi |
| Memory limit | 512Mi |

The backend uses Kubernetes Secret references to obtain the database username and password.

The configuration retrieves:

- `DB_USER` from `mysql-secret`.
- `DB_PASSWORD` from `mysql-secret`.

The backend communicates with MySQL through the Kubernetes Service DNS name:

```text
mysql:3306
```

### 11.2 Kubernetes Health Probes

The backend Deployment defines three probes.

| Probe | Purpose | Check |
|---|---|---|
| Startup | Checks whether the backend process has started | TCP port 5000 |
| Readiness | Checks application and database connectivity | HTTP `/health` |
| Liveness | Checks whether the backend process is responding | TCP port 5000 |

The readiness probe uses the backend health endpoint, which checks MySQL connectivity.

This prevents the backend Pod from receiving normal Service traffic until it is ready.

### 11.3 Backend Service

**Manifest:** `kubernetes/base/backend/service.yml`

The backend Service uses:

```yaml
type: ClusterIP
```

Configuration:

| Property | Value |
|---|---|
| Service name | `backend` |
| Service type | ClusterIP |
| Service port | 5000 |
| Target port | 5000 |

The backend is not directly exposed externally.

The frontend Nginx service forwards API requests to the backend using:

```text
http://backend:5000
```

Kubernetes DNS resolves the Service name and routes requests to healthy backend Pods.

## 12. Summary

The Node.js backend provides the application logic and REST API functionality for the User Directory application.

It uses Express.js to handle HTTP requests and MySQL2 to execute database operations.

The backend is containerized using Docker and deployed on AKS with two replicas, Kubernetes Service networking, resource requests and limits, and health probes.

The same backend Docker image is used across DEV, QE, and PROD environments, with environment-specific image tags managed through the Azure Pipelines and Kustomize deployment workflow.