# Student Management System – End-to-End DevOps Pipeline

[![CI Pipeline](https://github.com/alishbaamaqsood/student-management-devops/actions/workflows/ci.yml/badge.svg)](https://github.com/alishbaamaqsood/student-management-devops/actions/workflows/ci.yml)

**Course:** DevOps (SEN-429) – Assignment 2 (CEP, CLO-2) · Bahria University Karachi Campus

A Flask + PostgreSQL **Student Management System** (Add / View / Update / Delete students)
delivered through a complete DevOps workflow:

```
 Developer ──git push──▶ GitHub ──▶ GitHub Actions CI ──▶ Docker image ──▶ Deploy (Docker Compose)
   │                                (checkout, build,                       ▲
   │                                 lint, test, docker                     │
   │                                 smoke test, tf validate)               │
   ├── Terraform  ── provisions local Docker infrastructure (network, volume, DB, app)
   └── Ansible    ── configures an application server (deps, user, dirs, venv, env file)
```

| Tool | Purpose | Files |
|---|---|---|
| Git / GitHub | Source code management, branching | `.gitignore`, branches `main`, `development`, `feature/student-search` |
| GitHub Actions | Continuous Integration | `.github/workflows/ci.yml` |
| pytest + flake8 | Automated testing & code quality | `tests/test_app.py`, `pytest.ini`, `.flake8` |
| Docker / Compose | Containerization & deployment | `Dockerfile`, `docker-compose.yml`, `.dockerignore` |
| Terraform | Infrastructure as Code (Docker provider) | `terraform/*.tf`, `terraform/terraform.tfvars` |
| Ansible | Configuration management | `ansible/inventory.ini`, `ansible/playbook.yml`, `ansible/templates/` |
| Deploy scripts | Versioned deployment / updates | `deploy/deploy.ps1`, `deploy/deploy.sh` |

---

## Project structure

```
SMS-DEVOPS/
├── app/                     # Flask application
│   ├── app.py               # routes, model, REST API
│   ├── requirements.txt
│   ├── templates/           # HTML pages
│   └── static/style.css
├── tests/test_app.py        # automated test cases
├── Dockerfile
├── docker-compose.yml       # web + PostgreSQL services
├── .github/workflows/ci.yml # CI pipeline
├── terraform/               # IaC: versions.tf, variables.tf, main.tf, outputs.tf, terraform.tfvars
├── ansible/                 # inventory.ini, playbook.yml, templates/, run-ansible.ps1
└── deploy/                  # deploy.ps1 / deploy.sh
```

## Application features

| Function | Web UI | REST API |
|---|---|---|
| Add a student | `+ Add Student` button | `POST /api/students` |
| View all students | Home page `/` | `GET /api/students` |
| Update a student | `Edit` button | `PUT /api/students/<id>` |
| Delete a student | `Delete` button | `DELETE /api/students/<id>` |
| Search students (v1.1.0) | Search box | – |
| Health check | – | `GET /health` |

Input validation: required fields, valid email, semester 1–8, unique email and roll number.

---

## Prerequisites

Git, Docker Desktop (running), Python 3.12 (optional, for running tests locally) and Terraform.
Ansible runs inside a local Ubuntu container, so it does not need to be installed on Windows.

---

## Task 1 – Source Code Management (Git & GitHub)

Branches: `main` (stable), `development` (integration), `feature/student-search` (new feature).

```bash
git log --oneline --graph --all     # shows commits, branches and merges
git branch -a
```

Push to GitHub (create an empty repository first):

```bash
git remote add origin https://github.com/<your-username>/student-management-devops.git
git push -u origin main development feature/student-search
git push origin --tags
```

## Task 2 – Continuous Integration (GitHub Actions)

`.github/workflows/ci.yml` runs on every push / pull request to `main`, `development` and `feature/**`:

1. **Build & Test**: checkout → set up Python → install dependencies (build) → flake8 lint → import/build check → pytest with coverage → upload test results
2. **Docker Build & Smoke Test**: build image → `docker compose up` → call `/health` and the API → tear down
3. **Terraform Validate**: `terraform fmt -check`, `init`, `validate`

View it in GitHub → **Actions** tab.

## Task 3 – Automated Testing

```bash
pip install -r requirements-dev.txt
flake8 app tests
pytest
```

Or without installing Python:

```bash
docker run --rm -v "%cd%:/src" -w /src python:3.12-slim sh -c "pip install -q -r requirements-dev.txt && flake8 app tests && pytest"
```

Tests cover the health check, adding a student, validation errors, duplicate rejection, viewing all students,
updating, updating a missing student (404), deleting, the web form and search.

## Task 4 – Containerization (Docker)

```bash
docker build -t sms-app:1.0.0 .                     # build image
docker run -d --name sms-single -p 5000:5000 sms-app:1.0.0   # run single container (SQLite) on port 5000
docker ps
docker rm -f sms-single

docker compose up -d --build                        # app + PostgreSQL
docker compose ps                                   # port mapping 8080 -> 5000
```

Open http://localhost:8080

## Task 5 – Infrastructure as Code (Terraform + Docker provider)

Resources: `docker_network`, `docker_volume`, `docker_image` (postgres), `docker_container` (db),
`docker_image` (app, built from the Dockerfile), `docker_container` (app).
Input variables are in `variables.tf` / `terraform.tfvars`; outputs are in `outputs.tf`.

Database credentials are **not** committed. Create `terraform/secrets.auto.tfvars` (git-ignored, loaded automatically)
with the same values as `.env`:

```hcl
db_name     = "studentdb"
db_user     = "your_db_user"
db_password = "your_db_password"   # minimum 12 characters
```

```bash
cd terraform
terraform init
terraform validate
terraform plan
terraform apply          # type: yes
terraform output         # app_url = http://localhost:8081
terraform destroy        # type: yes
```

Override a variable: `terraform apply -var="app_external_port=9090" -var="environment=test"`

## Task 6 – Configuration Management (Ansible)

The inventory defines the `app_servers` group. The playbook:

1. Installs system dependencies (python3, venv, pip, curl, git)
2. Creates the application user and group
3. Creates the directory structure `/opt/sms/{app,config,logs}`
4. Deploys the application source code
5. Installs Python dependencies into a virtualenv
6. Generates the environment config file from a Jinja2 template
7. Installs a start script
8. Verifies the application (read-only check)

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass   # allow scripts in this terminal only
.\ansible\run-ansible.ps1
```

The script runs the playbook **twice**. Run 1 shows `changed=8`. Run 2 shows `changed=0`, which demonstrates **idempotency**.
The output is saved in `ansible/output/run1.txt` and `run2.txt`.

## Task 7 – Application Deployment

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

# Deploy version 1.0.0 (original release, tag v1.0.0)
git checkout v1.0.0
.\deploy\deploy.ps1 -Version 1.0.0

# Update: deploy version 1.1.0 (adds student search, merged from feature/student-search)
git checkout main
.\deploy\deploy.ps1 -Version 1.1.0
```

The version badge in the page header changes from `v1.0.0` to `v1.1.0`, and a search box appears.
Data in PostgreSQL survives the update because it is stored in the `db_data` volume.

Stop everything: `docker compose down` (add `-v` to also delete the database data).
