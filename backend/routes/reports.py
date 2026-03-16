import os
import datetime
from flask import Blueprint, request, jsonify, current_app, url_for
from werkzeug.utils import secure_filename
from utils.auth_helpers import token_required
from extensions import mysql

reports_bp = Blueprint('reports', __name__)

ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'mp4', 'mp3', 'm4a'}
UPLOAD_FOLDER = 'uploads'

def allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

@reports_bp.route('/api/reports', methods=['POST'])
@token_required
def submit_report(token_data=None):
    # Handle both JSON and form data
    if request.is_json:
        data = request.get_json()
        description = data.get('description')
        latitude = data.get('latitude')
        longitude = data.get('longitude')
    else:
        description = request.form.get('description')
        latitude = request.form.get('latitude')
        longitude = request.form.get('longitude')

    if not all([description, latitude, longitude]):
        return jsonify({'message': 'Description and location required'}), 400

    media_file = request.files.get('photo') if not request.is_json else None  # field name as sent from Flutter
    media_url = None

    if media_file and allowed_file(media_file.filename):
        filename = secure_filename(media_file.filename)
        upload_dir = os.path.join(current_app.root_path, UPLOAD_FOLDER)
        os.makedirs(upload_dir, exist_ok=True)
        file_path = os.path.join(upload_dir, filename)
        media_file.save(file_path)

        # Generate an accessible URL for the uploaded file
        media_url = url_for('static', filename=os.path.join(UPLOAD_FOLDER, filename), _external=True)

    cursor = mysql.connection.cursor()
    cursor.execute(
        "INSERT INTO reports (description, latitude, longitude, media_url, timestamp) VALUES (%s, %s, %s, %s, %s)",
        (description, latitude, longitude, media_url, datetime.datetime.utcnow())
    )
    mysql.connection.commit()
    cursor.close()
    return jsonify({'message': 'Report submitted successfully'}), 201

@reports_bp.route('/api/reports', methods=['GET'])
@token_required
def get_reports(token_data=None):
    cursor = mysql.connection.cursor()
    cursor.execute("SELECT * FROM reports ORDER BY timestamp DESC")
    reports = cursor.fetchall()
    cursor.close()

    reports_list = []
    for report in reports:
        reports_list.append({
            'id': report[0],
            'description': report[1],
            'latitude': float(report[2]),
            'longitude': float(report[3]),
            'media_url': report[4],
            'timestamp': report[5].isoformat() if report[5] else None
        })

    return jsonify(reports_list), 200
