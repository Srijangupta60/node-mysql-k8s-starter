# Frontend Application

## 1. Overview

The frontend is a lightweight web application developed using HTML, CSS, and JavaScript. It provides a user interface for managing user records stored in the MySQL database.

The application communicates with the Node.js backend through HTTP REST API endpoints. Nginx serves the frontend static files and acts as a reverse proxy for backend API requests.

**Technologies Used**

| Technology | Purpose |
|---|---|
| HTML5 | Defines the application structure |
| CSS3 | Application styling and responsive layout |
| JavaScript | Handles UI interactions and API communication |
| Nginx | Serves static files and forwards API requests |
| Docker | Packages the frontend application into a container |
| Kubernetes | Deploys and manages frontend replicas |

## 2. Frontend Directory Structure

All frontend-related source files are maintained inside the `frontend/` directory.

```text
frontend/
├── Dockerfile
├── index.html
├── styles.css
├── app.js
└── nginx.conf
```

### File Responsibilities

| File | Description |
|---|---|
| `index.html` | Defines the application layout, navigation, forms, and tables |
| `styles.css` | Contains application styling, layouts, buttons, tables, and responsive design |
| `app.js` | Handles frontend functionality, form submissions, API requests, and dynamic data rendering |
| `nginx.conf` | Configures Nginx to serve static content and proxy backend API requests |
| `Dockerfile` | Builds the frontend Docker image using Nginx Alpine |

## 3. Frontend Application Features

The application provides five main views for managing user records.

### 3.1 Home

The Home page displays the existing user records retrieved from the backend.

Displayed information:

- Name
- Fathername
- Address
- Pincode

The page also provides a refresh option to retrieve the latest records.

### 3.2 Add User

The AddUser view allows users to create a new record.

The form accepts:

- Name
- Fathername
- Address
- Pincode

All fields are mandatory. JavaScript performs client-side validation before submitting the request to the backend.

### 3.3 Get User

The GetUser view retrieves the latest user records from the backend and displays them in a table.

Users can fetch the records again using the refresh option.

### 3.4 Update User

The UpdateUser view displays existing records with an Update action.

When the user selects Update:

1. The selected row changes into editable input fields.
2. The user modifies the required information.
3. The Save action submits the updated information to the backend.
4. The table refreshes after a successful update.

A Cancel action allows the user to discard the current editing operation.

### 3.5 Delete User

The DeleteUser view displays existing records with a Delete action.

When the user selects Delete, the application asks for confirmation before sending the deletion request to the backend.

This prevents accidental deletion of records.

## 4. Frontend and Backend Communication

The frontend communicates with the Node.js backend using JavaScript's Fetch API.

The frontend uses relative API paths rather than directly accessing the backend container IP address or hostname.

The Nginx reverse proxy forwards requests to the backend service.

### API Communication Flow

```text
User Browser
     |
     | HTTP Request
     |
     v
   Nginx
     |
     | Reverse Proxy
     |
     v
Node.js Backend
     |
     | SQL Queries
     |
     v
  MySQL Database
     |
     | Query Results
     |
     v
Node.js Backend
     |
     | JSON Response
     |
     v
   Nginx
     |
     v
User Browser
```

### API Endpoints Used by the Frontend

| User Operation | HTTP Method | API Endpoint |
|---|---|---|
| Home | GET | `/app/home` |
| Get User | GET | `/app/getUser` |
| Add User | POST | `/app/addUser` |
| Update User | PUT | `/app/updateUser/:id` |
| Delete User | DELETE | `/app/deleteUser/:id` |

The frontend sends JSON request bodies for AddUser and UpdateUser operations.

It also handles unsuccessful HTTP responses, API validation errors, and backend connectivity failures.

## 5. Nginx Configuration

The frontend uses Nginx as its web server.

**Configuration file:** `frontend/nginx.conf`

Nginx performs two main responsibilities:

**1. Serving static content**

Nginx serves the frontend files from:

```text
/usr/share/nginx/html
```

The main entry point is:

```text
index.html
```

**2. Reverse proxy for backend requests**

The `/app/` location forwards API requests to:

```text
http://backend:5000
```

The `/health` location forwards health-check requests to the backend health endpoint.

The remaining requests are handled by Nginx using the configured static-file and `index.html` fallback behavior.

This allows the frontend to communicate with the backend without exposing the backend directly to end users.

## 6. Docker Implementation

The frontend is packaged into a Docker image using the official Nginx Alpine image.

**Dockerfile:** `frontend/Dockerfile`

```dockerfile
FROM nginx:alpine

COPY index.html /usr/share/nginx/html/index.html
COPY styles.css /usr/share/nginx/html/styles.css
COPY app.js /usr/share/nginx/html/app.js
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80
```

### Build the Frontend Image

From the project root:

```bash
docker build -t crud-frontend:latest ./frontend
```

### Run the Frontend Container Independently

```bash
docker run -d \
  --name crud-frontend \
  -p 8080:80 \
  crud-frontend:latest
```

The frontend can be accessed through:

```text
http://localhost:8080
```

For normal application execution, Docker Compose is used to start the frontend, backend, and MySQL services together.

## 7. Kubernetes Deployment

The frontend is deployed on Azure Kubernetes Service (AKS) using Kubernetes Deployment and Service resources.

**Kubernetes directory:**

```text
kubernetes/
├── base/
│   └── frontend/
│       ├── deployment.yml
│       └── service.yml
│
└── overlays/
    ├── dev/
    │   └── frontend-service-patch.yml
    ├── qe/
    │   └── frontend-route.yml
    └── prod/
        └── frontend-route.yml
```

### 7.1 Frontend Deployment

**Manifest:** `kubernetes/base/frontend/deployment.yml`

The Deployment manages two frontend replicas.

Configuration:

| Property | Value |
|---|---|
| Deployment name | `frontend` |
| Replicas | 2 |
| Container image | Frontend image stored in Azure Container Registry |
| Container port | 80 |
| CPU request | 100m |
| CPU limit | 300m |
| Memory request | 64Mi |
| Memory limit | 256Mi |
| Image pull policy | Always |

Using a Kubernetes Deployment allows Kubernetes to maintain the desired number of frontend Pods and recreate Pods when necessary.

### 7.2 Frontend Service

**Manifest:** `kubernetes/base/frontend/service.yml`

The base frontend Service uses:

```yaml
type: ClusterIP
```

It exposes port 80 and forwards traffic to the frontend Pods.

The backend and frontend communicate through Kubernetes Service networking.

### 7.3 Environment-Specific Exposure

The project uses separate Kustomize overlays for DEV, QE, and PROD.

| Environment | Exposure | Configuration |
|---|---|---|
| DEV | LoadBalancer | `frontend-service-patch.yml` changes the frontend Service type to LoadBalancer |
| QE | Application Load Balancer | HTTPRoute through the shared Azure Application Load Balancer Gateway |
| PROD | Application Load Balancer | HTTPRoute through the same shared Azure Gateway |

The QE and PROD HTTPRoutes currently use the following hostnames:

```text
QE   : qe.example.com
PROD : app.example.com
```

These are example hostnames in the manifests and require appropriate DNS configuration for actual browser access.

## 8. Frontend Deployment Using Docker Compose

For local development and testing, the frontend is deployed alongside the backend and MySQL using Docker Compose.

From the project root, execute:

```bash
docker compose up --build -d
```

Verify the running containers:

```bash
docker compose ps
```

Access the application:

```text
http://localhost:8080
```

View frontend logs:

```bash
docker compose logs -f frontend
```

The frontend container communicates with the backend using the Docker Compose service name:

```text
backend:5000
```

This communication happens through the internal Docker Compose network.

## 9. Summary

The frontend provides the user-facing layer of the application.

It uses HTML, CSS, and JavaScript to provide CRUD operations and communicates with the Node.js backend through REST API endpoints.

Nginx handles static content delivery and reverse proxy functionality, while Docker and Kubernetes provide the containerization and deployment platforms.

The same frontend Docker image is used across DEV, QE, and PROD, with environment-specific image tags managed through the Azure CI/CD pipeline and Kustomize overlays.
