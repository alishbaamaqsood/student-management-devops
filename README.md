# Student Management System – DevOps Pipeline

[![CI Pipeline](https://github.com/alishbaamaqsood/student-management-devops/actions/workflows/ci.yml/badge.svg)](https://github.com/alishbaamaqsood/student-management-devops/actions/workflows/ci.yml)

| | |
|---|---|
| **Course** | DevOps (SEN-429), Assignment 2 (Complex Engineering Problem, CLO-2) |
| **Student** | Alishba Maqsood Alam (02-131232-118) |
| **Class** | BSE-7C, Fall 2026 |
| **Instructor** | Engr. Muhammad Faisal |
| **University** | Bahria University, Karachi Campus |

A web-based Student Management System (Flask + PostgreSQL) with an automated DevOps workflow:
source control, CI, automated testing, Docker, Terraform, Ansible and deployment.

## Tools used

| Task | Tool | Files |
|---|---|---|
| 1. Source code management | Git, GitHub | branches `main`, `development`, `feature/student-search` |
| 2. Continuous integration | GitHub Actions | `.github/workflows/ci.yml` |
| 3. Testing and code quality | pytest, flake8 | `tests/test_app.py`, `pytest.ini`, `.flake8` |
| 4. Containerization | Docker, Docker Compose | `Dockerfile`, `docker-compose.yml` |
| 5. Infrastructure as Code | Terraform (Docker provider) | `terraform/` |
| 6. Configuration management | Ansible | `ansible/inventory.ini`, `ansible/playbook.yml` |
| 7. Deployment | Docker Compose | `docker-compose.yml`, `deploy/deploy.ps1` |

## Application features

| Function | Web page | REST API |
|---|---|---|
| Add a student | **+ Add Student** button | `POST /api/students` |
| View all students | Home page | `GET /api/students` |
| Update a student | **Edit** button | `PUT /api/students/<id>` |
| Delete a student | **Delete** button | `DELETE /api/students/<id>` |
| Search (added in v1.1.0) | Search box | – |
| Health check | – | `GET /health` |

## Project structure

```
SMS-DEVOPS/
├── app/                      Flask application (app.py, templates, static, requirements.txt)
├── tests/test_app.py         10 automated test cases
├── .github/workflows/ci.yml  GitHub Actions pipeline
├── Dockerfile
├── docker-compose.yml        web + PostgreSQL services
├── terraform/                versions.tf, variables.tf, main.tf, outputs.tf, terraform.tfvars
├── ansible/                  inventory.ini, playbook.yml, templates/, run-ansible.ps1, output/
├── deploy/                   deploy.ps1, deploy.sh
└── README.md
```

## Setup

Requirements: Git, Docker Desktop (running) and Terraform. Ansible runs inside a container, so it does not
need to be installed on Windows.

```powershell
git clone https://github.com/alishbaamaqsood/student-management-devops.git
cd student-management-devops
```

Create a `.env` file in the project folder (it is git-ignored, so passwords are never committed):

```
APP_VERSION=1.1.0
APP_PORT=8080
SECRET_KEY=any-random-text
POSTGRES_DB=studentdb
POSTGRES_USER=sms_admin
POSTGRES_PASSWORD=choose-a-password
```

To run PowerShell scripts in the current terminal:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

---

## Task 1: Source Code Management

Repository: https://github.com/alishbaamaqsood/student-management-devops

- `main`: stable releases (tags `v1.0.0` and `v1.1.0`)
- `development`: integration branch
- `feature/student-search`: new search feature, merged into `development` and then into `main`

```powershell
git log --oneline --graph --all
git branch -a
```

## Task 2: Continuous Integration

The pipeline runs automatically on every push and pull request to `main`, `development` and `feature/**`.

| Job | Steps |
|---|---|
| Build & Test | checkout, set up Python, install dependencies, flake8, build check, pytest with coverage |
| Docker Build & Smoke Test | build image, `docker compose up`, test `/health` and the API, tear down |
| Terraform Validate | `terraform fmt -check`, `init`, `validate` |

Results: **Actions** tab of the repository.

## Task 3: Automated Testing

10 test cases: health check, add, validation error, duplicate rejection, view all, update, update missing
student (404), delete, web form, and search.

Without installing Python (PowerShell):

```powershell
docker run --rm -v "${PWD}:/src" -w /src python:3.12-slim sh -c "pip install -q -r requirements-dev.txt && flake8 app tests && pytest"
```

With Python installed:

```powershell
pip install -r requirements-dev.txt
flake8 app tests
pytest
```

## Task 4: Containerization

```powershell
docker build -t sms-app:1.0.0 .
docker run -d --name sms-single -p 5000:5000 sms-app:1.0.0    # single container, http://localhost:5000
docker ps
docker rm -f sms-single

docker compose up -d --build                                  # app + PostgreSQL, http://localhost:8080
docker compose ps
```

## Task 5: Infrastructure as Code

Terraform uses the local Docker provider (no paid cloud) and creates 6 resources: a network, a volume,
the PostgreSQL image and container, and the application image and container (port 8081).

The database credentials are not committed. Create `terraform/secrets.auto.tfvars` (git-ignored) with the
same values as `.env`:

```hcl
db_name     = "studentdb"
db_user     = "sms_admin"
db_password = "choose-a-password"   # at least 12 characters
```

```powershell
cd terraform
terraform init
terraform validate
terraform plan
terraform apply       # type yes
terraform output      # app_url = http://localhost:8081
terraform destroy     # type yes
cd ..
```

## Task 6: Configuration Management

The playbook configures an Ubuntu 24.04 container (`sms-ansible-node`) as the application server:
installs dependencies, creates the app user and directories, copies the code, installs Python packages
into a virtual environment, and writes the environment file and start script.

```powershell
.\ansible\run-ansible.ps1
```

The script runs the playbook twice. Run 1 reports `changed=8`, and run 2 reports `changed=0`, which shows
idempotency. The output is saved in `ansible/output/run1.txt` and `run2.txt`.

## Task 7: Deployment

```powershell
# Deploy version 1.0.0
git checkout v1.0.0
.\deploy\deploy.ps1 -Version 1.0.0

# Update to version 1.1.0 (adds search)
git checkout main
.\deploy\deploy.ps1 -Version 1.1.0
```

Open http://localhost:8080. After the update, the header shows `v1.1.0` and the search box appears.
Student data is kept, because PostgreSQL stores it in the `db_data` volume.

Stop the application:

```powershell
docker compose down          # add -v to also delete the database data
docker rm -f sms-ansible-node
```
