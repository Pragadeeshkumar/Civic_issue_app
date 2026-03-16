from flask import Flask
from config import Config
from flask_cors import CORS
from extensions import mysql

app = Flask(__name__)
app.config.from_object(Config)

# Initialize extensions
mysql.init_app(app)

# Import routes after initializing extensions
from routes.auth import auth_bp
from routes.reports import reports_bp

CORS(app)

app.register_blueprint(auth_bp)
app.register_blueprint(reports_bp)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)
