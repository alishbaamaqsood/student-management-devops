"""Student Management System - Flask application.

Features: Add, View, Update and Delete students (CRUD) through both
an HTML web interface and a JSON REST API.
"""
import os
import time

from flask import Flask, flash, jsonify, redirect, render_template, request, url_for
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy.exc import OperationalError

db = SQLAlchemy()


class Student(db.Model):
    __tablename__ = "students"

    id = db.Column(db.Integer, primary_key=True)
    name = db.Column(db.String(100), nullable=False)
    email = db.Column(db.String(120), unique=True, nullable=False)
    roll_no = db.Column(db.String(30), unique=True, nullable=False)
    department = db.Column(db.String(80), nullable=False)
    semester = db.Column(db.Integer, nullable=False, default=1)

    def to_dict(self):
        return {
            "id": self.id,
            "name": self.name,
            "email": self.email,
            "roll_no": self.roll_no,
            "department": self.department,
            "semester": self.semester,
        }


REQUIRED_FIELDS = ("name", "email", "roll_no", "department", "semester")


def validate(data):
    """Return an error message if the student data is invalid, otherwise None."""
    for field in REQUIRED_FIELDS:
        if not str(data.get(field, "")).strip():
            return f"'{field}' is required"
    if "@" not in data["email"]:
        return "Invalid email address"
    try:
        semester = int(data["semester"])
    except (TypeError, ValueError):
        return "Semester must be a number"
    if not 1 <= semester <= 8:
        return "Semester must be between 1 and 8"
    return None


def duplicate_exists(data, exclude_id=None):
    query = Student.query.filter(
        (Student.email == data["email"].strip()) | (Student.roll_no == data["roll_no"].strip())
    )
    if exclude_id is not None:
        query = query.filter(Student.id != exclude_id)
    return query.first() is not None


def apply(student, data):
    student.name = data["name"].strip()
    student.email = data["email"].strip()
    student.roll_no = data["roll_no"].strip()
    student.department = data["department"].strip()
    student.semester = int(data["semester"])


def init_database(retries=30, delay=2):
    """Create tables, retrying while the database container is still starting."""
    for attempt in range(1, retries + 1):
        try:
            db.create_all()
            # Close pooled connections so forked Gunicorn workers open their own
            # (skipped for SQLite, where disposing would drop an in-memory database)
            if db.engine.url.get_backend_name() != "sqlite":
                db.engine.dispose()
            return
        except OperationalError:
            if attempt == retries:
                raise
            print(f"Database not ready (attempt {attempt}/{retries}), retrying in {delay}s...")
            time.sleep(delay)


def create_app(config=None):
    app = Flask(__name__)
    app.config["SQLALCHEMY_DATABASE_URI"] = os.environ.get(
        "DATABASE_URL", "sqlite:///students.db"
    )
    app.config["SECRET_KEY"] = os.environ.get("SECRET_KEY", "dev-secret-key")
    app.config["APP_VERSION"] = os.environ.get("APP_VERSION", "1.1.0")
    if config:
        app.config.update(config)

    db.init_app(app)
    with app.app_context():
        init_database()

    @app.context_processor
    def inject_version():
        return {"app_version": app.config["APP_VERSION"]}

    # ------------------------------------------------------------------ #
    # Health check (used by Docker, Terraform and the deploy scripts)
    # ------------------------------------------------------------------ #
    @app.route("/health")
    def health():
        return jsonify(status="ok", version=app.config["APP_VERSION"])

    # ------------------------------------------------------------------ #
    # Web interface
    # ------------------------------------------------------------------ #
    @app.route("/")
    def index():
        search = request.args.get("q", "").strip()
        query = Student.query
        if search:
            like = f"%{search}%"
            query = query.filter(
                Student.name.ilike(like) | Student.roll_no.ilike(like)
                | Student.department.ilike(like)
            )
        students = query.order_by(Student.id).all()
        return render_template("index.html", students=students, search=search)

    @app.route("/students/add", methods=["GET", "POST"])
    def add_student():
        if request.method == "POST":
            data = request.form.to_dict()
            error = validate(data)
            if not error and duplicate_exists(data):
                error = "A student with this email or roll number already exists"
            if error:
                flash(error, "error")
                return render_template("form.html", student=data, mode="add"), 400
            student = Student()
            apply(student, data)
            db.session.add(student)
            db.session.commit()
            flash(f"Student '{student.name}' added successfully", "success")
            return redirect(url_for("index"))
        return render_template("form.html", student={}, mode="add")

    @app.route("/students/<int:student_id>/edit", methods=["GET", "POST"])
    def edit_student(student_id):
        student = db.get_or_404(Student, student_id)
        if request.method == "POST":
            data = request.form.to_dict()
            error = validate(data)
            if not error and duplicate_exists(data, exclude_id=student_id):
                error = "A student with this email or roll number already exists"
            if error:
                flash(error, "error")
                data["id"] = student_id
                return render_template("form.html", student=data, mode="edit"), 400
            apply(student, data)
            db.session.commit()
            flash(f"Student '{student.name}' updated successfully", "success")
            return redirect(url_for("index"))
        return render_template("form.html", student=student.to_dict(), mode="edit")

    @app.route("/students/<int:student_id>/delete", methods=["POST"])
    def delete_student(student_id):
        student = db.get_or_404(Student, student_id)
        db.session.delete(student)
        db.session.commit()
        flash(f"Student '{student.name}' deleted", "success")
        return redirect(url_for("index"))

    # ------------------------------------------------------------------ #
    # REST API
    # ------------------------------------------------------------------ #
    @app.route("/api/students", methods=["GET"])
    def api_list():
        return jsonify([s.to_dict() for s in Student.query.order_by(Student.id).all()])

    @app.route("/api/students/<int:student_id>", methods=["GET"])
    def api_get(student_id):
        return jsonify(db.get_or_404(Student, student_id).to_dict())

    @app.route("/api/students", methods=["POST"])
    def api_create():
        data = request.get_json(silent=True) or {}
        error = validate(data)
        if error:
            return jsonify(error=error), 400
        if duplicate_exists(data):
            return jsonify(error="Duplicate email or roll number"), 409
        student = Student()
        apply(student, data)
        db.session.add(student)
        db.session.commit()
        return jsonify(student.to_dict()), 201

    @app.route("/api/students/<int:student_id>", methods=["PUT"])
    def api_update(student_id):
        student = db.get_or_404(Student, student_id)
        data = {**student.to_dict(), **(request.get_json(silent=True) or {})}
        error = validate(data)
        if error:
            return jsonify(error=error), 400
        if duplicate_exists(data, exclude_id=student_id):
            return jsonify(error="Duplicate email or roll number"), 409
        apply(student, data)
        db.session.commit()
        return jsonify(student.to_dict())

    @app.route("/api/students/<int:student_id>", methods=["DELETE"])
    def api_delete(student_id):
        student = db.get_or_404(Student, student_id)
        db.session.delete(student)
        db.session.commit()
        return jsonify(message="Student deleted"), 200

    @app.errorhandler(404)
    def not_found(_err):
        if request.path.startswith("/api/"):
            return jsonify(error="Student not found"), 404
        return render_template("404.html"), 404

    return app


if __name__ == "__main__":
    create_app().run(host="0.0.0.0", port=int(os.environ.get("PORT", 5000)))
