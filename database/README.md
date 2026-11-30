# MySQL Database

## 1. Overview

MySQL 8.0 is used as the database layer of the User Directory CRUD application.

It stores user information submitted through the frontend and processed by the Node.js backend.

The backend communicates with MySQL using the `mysql2/promise` package and a configured connection pool.

The database is deployed in two ways:

1. **Local Development:** MySQL runs as a Docker Compose service with a named volume for persistent storage.
2. **Kubernetes Deployment:** MySQL runs as a StatefulSet with a PersistentVolumeClaim (PVC) for persistent storage.

**Technologies Used**

| Technology | Purpose |
|---|---|
| MySQL 8.0 | Relational database |
| SQL | Database and table initialization |
| Docker | Runs MySQL as a container |
| Docker Named Volume | Persists local database files |
| Kubernetes StatefulSet | Manages the MySQL Pod |
| Kubernetes PersistentVolumeClaim | Requests persistent database storage |
| Kubernetes ConfigMap | Provides the initialization SQL script |
| Kubernetes Secret | Supplies database credentials |

## 2. Database Directory Structure

The database initialization script is maintained inside the `database/` directory.

```text
database/
└── init.sql
```

The Kubernetes database configuration is maintained separately:

```text
kubernetes/
└── base/
    └── database/
        ├── configmap.yml
        ├── pvc.yml
        ├── secret.yml
        ├── service.yml
        └── statefulset.yml
```

### File Responsibilities

| File | Description |
|---|---|
| `database/init.sql` | Creates the application database table |
| `configmap.yml` | Stores the SQL initialization script for Kubernetes |
| `pvc.yml` | Defines persistent storage requirements |
| `secret.yml` | Supplies MySQL credentials |
| `service.yml` | Provides internal DNS-based access to MySQL |
| `statefulset.yml` | Deploys and manages the MySQL database Pod |

## 3. Database Configuration

The application uses the following database:

| Property | Value |
|---|---|
| Database Engine | MySQL |
| Image | `mysql:8.0` |
| Database Name | `cruddb` |
| Database Port | `3306` |
| Main Table | `users` |

The backend connects to MySQL using the internal service hostname.

```text
DB_HOST=mysql
DB_PORT=3306
DB_NAME=cruddb
```

The hostname differs depending on the deployment platform:

- Docker Compose resolves `mysql` through its internal service network.
- Kubernetes resolves `mysql` through its internal Service DNS.

## 4. Database Schema

**SQL File:** `database/init.sql`

The initialization script selects the `cruddb` database and creates the `users` table if it does not already exist.

```sql
USE cruddb;

CREATE TABLE IF NOT EXISTS users (
    id INT UNSIGNED NOT NULL AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    fathername VARCHAR(100) NOT NULL,
    address VARCHAR(255) NOT NULL,
    pincode VARCHAR(20) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id)
);
```

### Users Table Structure

| Column | Data Type | Description |
|---|---|---|
| `id` | INT UNSIGNED | Unique auto-incremented user ID |
| `name` | VARCHAR(100) | User's name |
| `fathername` | VARCHAR(100) | Father's name |
| `address` | VARCHAR(255) | User's address |
| `pincode` | VARCHAR(20) | Postal PIN code |
| `created_at` | TIMESTAMP | Record creation timestamp |
| `updated_at` | TIMESTAMP | Last record update timestamp |

### Primary Key

The `id` column is configured as the primary key.

It uses:

```sql
AUTO_INCREMENT
```

This automatically generates a unique ID whenever a new record is inserted.

### Automatic Timestamps

The table contains two timestamp columns:

- `created_at`: Automatically records when the user record is created.
- `updated_at`: Automatically records when the user record is created and updates when the record is modified.

## 5. MySQL Initialization

The database initialization script is executed when the MySQL container initializes an empty database data directory.

The script:

1. Selects the `cruddb` database.
2. Creates the `users` table if it does not already exist.
3. Defines the required columns.
4. Configures the primary key and automatic timestamps.

The same SQL initialization logic is used in both Docker Compose and Kubernetes.

**Important:** MySQL initialization scripts are not automatically executed again when an existing database is started with an already-initialized data directory.

For example, modifying `init.sql` does not automatically modify an existing table or rerun the initialization script against an existing database volume.

Database schema changes must be handled separately for existing databases.

## 6. Docker Compose Implementation

For local development, MySQL is deployed as one of the services defined in `docker-compose.yml`.

### MySQL Service Configuration

```yaml
mysql:
  image: mysql:8.0
  environment:
    MYSQL_ROOT_PASSWORD: rootpassword
    MYSQL_DATABASE: cruddb
    MYSQL_USER: cruduser
    MYSQL_PASSWORD: crudpassword
  volumes:
    - mysql_data:/var/lib/mysql
    - ./database/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
  healthcheck:
    test:
      - CMD-SHELL
      - mysqladmin ping -h localhost -u root -p$${MYSQL_ROOT_PASSWORD} --silent
    interval: 5s
    timeout: 5s
    retries: 20
  restart: unless-stopped
```

### Environment Variables

| Variable | Purpose |
|---|---|
| `MYSQL_ROOT_PASSWORD` | Sets the MySQL root password |
| `MYSQL_DATABASE` | Creates the `cruddb` database during initialization |
| `MYSQL_USER` | Creates the application database user |
| `MYSQL_PASSWORD` | Sets the application database user's password |

These are demonstration credentials configured for the local learning environment.

### SQL Initialization Mount

The following volume mount connects the initialization script to MySQL:

```yaml
- ./database/init.sql:/docker-entrypoint-initdb.d/init.sql:ro
```

The MySQL container executes initialization scripts from `/docker-entrypoint-initdb.d/` when initializing an empty data directory.

The `ro` flag mounts the SQL script as read-only.

### Persistent Storage Using Docker Named Volumes

The Compose configuration defines:

```yaml
volumes:
  mysql_data:
```

The MySQL data directory is mounted at:

```text
/var/lib/mysql
```

This ensures that database files are stored in a Docker-managed named volume rather than only inside the container's writable layer.

If the MySQL container is removed and recreated, its database records remain available as long as the named volume is retained.

**Note:** Running `docker compose down` removes containers and the network but preserves the named volume. Running `docker compose down -v` also removes the volume and its database data.

### MySQL Health Check

Docker Compose defines a health check using:

```bash
mysqladmin ping
```

This verifies whether MySQL is responding to health-check requests.

The backend service depends on MySQL becoming healthy before startup.

## 7. Kubernetes Implementation

For Kubernetes deployment, MySQL is managed using a StatefulSet and persistent storage.

The database manifests are maintained inside:

```text
kubernetes/base/database/
```

The database resources are included in the base Kustomize configuration and deployed through the environment-specific overlays.

## 8. Kubernetes Secret

**Manifest:** `kubernetes/base/database/secret.yml`

The project uses a Kubernetes Secret named:

```text
mysql-secret
```

It provides three credential values:

- `MYSQL_ROOT_PASSWORD`
- `MYSQL_USER`
- `MYSQL_PASSWORD`

The Secret uses:

```yaml
type: Opaque
```

The StatefulSet retrieves these values using `secretKeyRef` rather than hardcoding credential values directly inside the container environment configuration.

The current manifest contains Base64-encoded demonstration values.

**Security note:** Base64 encoding is not encryption. These credentials are intended for this learning project and should not be reused in production environments.

## 9. Kubernetes ConfigMap

**Manifest:** `kubernetes/base/database/configmap.yml`

The ConfigMap is named:

```text
mysql-init-script
```

It contains the MySQL initialization SQL script.

The ConfigMap stores the SQL script under:

```text
init.sql
```

The StatefulSet mounts this ConfigMap into the MySQL container at:

```text
/docker-entrypoint-initdb.d/init.sql
```

The ConfigMap provides the initialization script without embedding the complete SQL file directly inside the StatefulSet manifest.

## 10. Kubernetes PersistentVolumeClaim

**Manifest:** `kubernetes/base/database/pvc.yml`

The project defines a PersistentVolumeClaim named:

```text
mysql-pvc
```

Storage configuration:

| Property | Value |
|---|---|
| PVC Name | `mysql-pvc` |
| Requested Storage | 2Gi |
| Access Mode | ReadWriteOnce |

The PVC requests persistent storage for the MySQL database.

The StatefulSet mounts this storage inside the container at:

```text
/var/lib/mysql
```

This ensures that database files are not dependent only on the lifetime of the MySQL Pod.

The actual persistent volume provisioning depends on the StorageClass available in the AKS cluster.

## 11. Kubernetes StatefulSet

**Manifest:** `kubernetes/base/database/statefulset.yml`

MySQL is deployed using a Kubernetes StatefulSet.

Configuration:

| Property | Value |
|---|---|
| StatefulSet Name | `mysql` |
| Replicas | 1 |
| Container Image | `mysql:8.0` |
| Container Port | 3306 |
| Service Name | `mysql` |
| Persistent Storage | `mysql-pvc` |

### Why StatefulSet?

A StatefulSet is suitable for stateful applications such as databases because it provides stable Pod identity and persistent volume associations.

Unlike a stateless frontend or backend Deployment, MySQL maintains application data that must survive Pod recreation.

This project uses a single MySQL replica for learning purposes. Database replication and high availability are outside the scope of this deployment.

### Persistent Volume Mount

The StatefulSet mounts the PVC into:

```text
/var/lib/mysql
```

It also mounts the initialization ConfigMap into:

```text
/docker-entrypoint-initdb.d/init.sql
```

The SQL initialization script is mounted as read-only.

### Database Health Probes

The StatefulSet defines three health probes.

| Probe | Purpose |
|---|---|
| Startup Probe | Checks whether MySQL has started successfully |
| Readiness Probe | Checks whether MySQL is ready to accept connections |
| Liveness Probe | Checks whether the MySQL process is responding |

The probes execute:

```bash
mysqladmin ping
```

They use the MySQL root password supplied through the environment variable.

### Resource Allocation

The StatefulSet specifies the following resource requests and limits:

| Resource | Request | Limit |
|---|---:|---:|
| CPU | 250m | 1 CPU |
| Memory | 512Mi | 1Gi |

These values define the requested resources and maximum resource allocation for the MySQL container.

## 12. Kubernetes MySQL Service

**Manifest:** `kubernetes/base/database/service.yml`

The project creates a headless Kubernetes Service named:

```text
mysql
```

Its configuration includes:

```yaml
clusterIP: None
```

The Service exposes port:

```text
3306
```

### Why a Headless Service?

A headless Service does not allocate a regular ClusterIP.

Instead, Kubernetes DNS provides discovery of the selected MySQL Pod endpoints.

The backend uses the Service hostname:

```text
mysql:3306
```

This allows the backend to communicate with the database without using a hardcoded Pod IP address.

## 13. Database Connectivity Flow

The frontend does not communicate directly with MySQL.

All database operations are handled by the backend.

```text
Frontend
    |
    | HTTP Request
    v
Nginx Reverse Proxy
    |
    v
Node.js Backend
    |
    | DB_HOST=mysql
    | DB_PORT=3306
    v
MySQL Kubernetes Service
    |
    v
MySQL StatefulSet Pod
    |
    v
Persistent Volume
```

The backend retrieves database credentials through environment variables.

In Kubernetes, the username and password are obtained from the `mysql-secret` Secret.

The StatefulSet uses the same Secret to configure MySQL.

## 14. Useful Database Commands

### Docker Compose

Start the application:

```bash
docker compose up --build -d
```

Check MySQL container status:

```bash
docker compose ps mysql
```

View MySQL logs:

```bash
docker compose logs -f mysql
```

Open a MySQL shell:

```bash
docker compose exec mysql mysql -u root -p
```

Once connected, execute:

```sql
SHOW DATABASES;

USE cruddb;

SHOW TABLES;

DESCRIBE users;

SELECT * FROM users;
```

Stop the application without deleting database data:

```bash
docker compose down
```

### Kubernetes

Check MySQL Pods in DEV:

```bash
kubectl get pods -n crud-dev
```

Check MySQL StatefulSet:

```bash
kubectl get statefulset -n crud-dev
```

Check the MySQL Service:

```bash
kubectl get service mysql -n crud-dev
```

Check the PersistentVolumeClaim:

```bash
kubectl get pvc -n crud-dev
```

View MySQL logs:

```bash
kubectl logs statefulset/mysql -n crud-dev
```

Open a MySQL shell inside the Pod:

```bash
kubectl exec -it mysql-0 -n crud-dev -- sh
```

Connect to MySQL from inside the container:

```bash
mysql -u root -p
```

## 15. Summary

MySQL provides the persistent data storage layer of the User Directory CRUD application.

The Node.js backend communicates with MySQL through a connection pool and performs all database operations.

For local development, Docker Compose manages MySQL with a named volume for persistent storage.

For Kubernetes deployment, MySQL runs as a StatefulSet with a PersistentVolumeClaim, ConfigMap, Secret, and headless Service.

This setup demonstrates the deployment and management of a stateful database alongside containerized frontend and backend applications.