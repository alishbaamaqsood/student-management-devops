"""Automated tests for the Student Management System (Task 3).

Run with:  pytest -v
"""
import os
import sys

import pytest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "app"))

from app import create_app, db  # noqa: E402

SAMPLE = {
    "name": "Ali Khan",
    "email": "ali@example.com",
    "roll_no": "02-131222-001",
    "department": "Software Engineering",
    "semester": 7,
}


@pytest.fixture
def client():
    app = create_app({
        "TESTING": True,
        "SQLALCHEMY_DATABASE_URI": "sqlite:///:memory:",
        "APP_VERSION": "test",
    })
    with app.test_client() as client:
        yield client
    with app.app_context():
        db.drop_all()


def create(client, **overrides):
    return client.post("/api/students", json={**SAMPLE, **overrides})


# ---------- Health ----------
def test_health_check(client):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.get_json()["status"] == "ok"


# ---------- 1. Add a student ----------
def test_add_student(client):
    res = create(client)
    assert res.status_code == 201
    body = res.get_json()
    assert body["id"] == 1
    assert body["name"] == "Ali Khan"


def test_add_student_validation_error(client):
    res = create(client, email="not-an-email")
    assert res.status_code == 400
    assert "email" in res.get_json()["error"].lower()


def test_add_duplicate_student_rejected(client):
    create(client)
    res = create(client)
    assert res.status_code == 409


# ---------- 2. View all students ----------
def test_view_all_students(client):
    create(client)
    create(client, email="sara@example.com", roll_no="02-131222-002", name="Sara Ahmed")
    res = client.get("/api/students")
    assert res.status_code == 200
    names = [s["name"] for s in res.get_json()]
    assert names == ["Ali Khan", "Sara Ahmed"]


# ---------- 3. Update a student ----------
def test_update_student(client):
    create(client)
    res = client.put("/api/students/1", json={"semester": 8, "department": "Computer Science"})
    assert res.status_code == 200
    body = res.get_json()
    assert body["semester"] == 8
    assert body["department"] == "Computer Science"


def test_update_missing_student_returns_404(client):
    res = client.put("/api/students/99", json={"semester": 2})
    assert res.status_code == 404


# ---------- 4. Delete a student ----------
def test_delete_student(client):
    create(client)
    res = client.delete("/api/students/1")
    assert res.status_code == 200
    assert client.get("/api/students/1").status_code == 404
    assert client.get("/api/students").get_json() == []


# ---------- Web UI ----------
def test_web_add_and_list(client):
    res = client.post("/students/add", data=SAMPLE, follow_redirects=True)
    assert res.status_code == 200
    assert b"Ali Khan" in res.data
    assert b"added successfully" in res.data


# ---------- Search (v1.1.0) ----------
def test_search_students(client):
    create(client)
    create(client, email="sara@example.com", roll_no="02-131222-002", name="Sara Ahmed")
    res = client.get("/?q=Sara")
    assert res.status_code == 200
    assert b"Sara Ahmed" in res.data
    assert b"Ali Khan" not in res.data
